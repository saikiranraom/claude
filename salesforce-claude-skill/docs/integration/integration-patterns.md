# Integration Patterns

## Table of Contents
- [Overview](#overview)
- [Pattern 1: Request-Reply (Synchronous)](#pattern-1-request-reply-synchronous)
- [Pattern 2: Fire and Forget (Asynchronous)](#pattern-2-fire-and-forget-asynchronous)
- [Pattern 3: Batch Data Sync](#pattern-3-batch-data-sync)
- [Pattern 4: Remote Call-In](#pattern-4-remote-call-in)
- [Pattern 5: UI Update Based on Data Changes](#pattern-5-ui-update-based-on-data-changes)
- [Pattern 6: Data Virtualization](#pattern-6-data-virtualization)
- [Named Credentials](#named-credentials)
- [Error Handling and Retry](#error-handling-and-retry)
- [Platform Events](#platform-events)
- [Governor Limits for Integration](#governor-limits-for-integration)
- [Choosing a Pattern](#choosing-a-pattern)

---

## Overview

Salesforce integration follows patterns from the **Salesforce Integration Patterns and Practices** guide. Each pattern addresses a specific use case defined by:

- **Direction**: Outbound (SF → External) or Inbound (External → SF)
- **Timing**: Synchronous (real-time) or Asynchronous (near-real-time/batch)
- **Type**: Process, data, or virtual

## Pattern 1: Request-Reply (Synchronous)

Salesforce calls an external system and waits for a response. Used for real-time lookups, address validation, credit checks.

### HTTP Callout

```apex
public with sharing class ExternalServiceCallout {
    
    private static final String NAMED_CRED = 'callout:External_Service';
    
    public static OrderResponse createOrder(String accountId, Decimal amount) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(NAMED_CRED + '/api/v1/orders');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(30000); // 30 seconds
        
        Map<String, Object> body = new Map<String, Object>{
            'accountId' => accountId,
            'amount' => amount,
            'currency' => 'USD'
        };
        req.setBody(JSON.serialize(body));
        
        Http http = new Http();
        HttpResponse res = http.send(req);
        
        if (res.getStatusCode() == 200 || res.getStatusCode() == 201) {
            return (OrderResponse) JSON.deserialize(res.getBody(), OrderResponse.class);
        } else {
            throw new IntegrationException(
                'Order creation failed: ' + res.getStatusCode() + ' ' + res.getBody()
            );
        }
    }
    
    public class OrderResponse {
        public String orderId;
        public String status;
        public String message;
    }
    
    public class IntegrationException extends Exception {}
}
```

### SOAP Callout (WSDL-Generated)

```apex
// After generating Apex from WSDL via Setup → Apex Classes → Generate from WSDL
public with sharing class SapOrderService {
    
    public static String submitOrder(Order__c order) {
        sapOrderWsdl.OrderServicePort port = new sapOrderWsdl.OrderServicePort();
        port.endpoint_x = 'callout:SAP_System/order-service';
        port.timeout_x = 60000;
        
        sapOrderWsdl.OrderRequest request = new sapOrderWsdl.OrderRequest();
        request.orderId = order.Name;
        request.quantity = Integer.valueOf(order.Quantity__c);
        request.productCode = order.Product_Code__c;
        
        sapOrderWsdl.OrderResponse response = port.submitOrder(request);
        return response.confirmationNumber;
    }
}
```

## Pattern 2: Fire and Forget (Asynchronous)

Salesforce sends a message to an external system without waiting for a response. Used for notifications, event propagation.

### @future Callout

```apex
public with sharing class NotificationService {
    
    @future(callout=true)
    public static void sendNotification(String recordId, String eventType) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Notification_Service/api/events');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        
        Map<String, Object> payload = new Map<String, Object>{
            'recordId' => recordId,
            'eventType' => eventType,
            'timestamp' => Datetime.now().formatGMT('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'')
        };
        req.setBody(JSON.serialize(payload));
        
        Http http = new Http();
        HttpResponse res = http.send(req);
        
        if (res.getStatusCode() != 200 && res.getStatusCode() != 202) {
            // Log the failure for retry
            Integration_Log__c log = new Integration_Log__c(
                Record_Id__c = recordId,
                Event_Type__c = eventType,
                Status__c = 'Failed',
                Error_Message__c = res.getStatusCode() + ': ' + res.getBody()
            );
            insert log;
        }
    }
}
```

### Queueable Callout (Chainable)

```apex
public class OrderSyncQueueable implements Queueable, Database.AllowsCallouts {
    
    private List<Id> orderIds;
    
    public OrderSyncQueueable(List<Id> orderIds) {
        this.orderIds = orderIds;
    }
    
    public void execute(QueueableContext context) {
        List<Order__c> orders = [
            SELECT Id, Name, Total_Amount__c, Status__c
            FROM Order__c
            WHERE Id IN :orderIds
        ];
        
        for (Order__c ord : orders) {
            try {
                syncOrderToErp(ord);
                ord.Sync_Status__c = 'Synced';
                ord.Last_Sync_Date__c = Datetime.now();
            } catch (Exception e) {
                ord.Sync_Status__c = 'Failed';
                ord.Sync_Error__c = e.getMessage().left(255);
            }
        }
        
        update orders;
    }
    
    private void syncOrderToErp(Order__c ord) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:ERP_System/api/orders');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(JSON.serialize(new Map<String, Object>{
            'sfOrderId' => ord.Name,
            'amount' => ord.Total_Amount__c
        }));
        
        Http http = new Http();
        HttpResponse res = http.send(req);
        
        if (res.getStatusCode() < 200 || res.getStatusCode() >= 300) {
            throw new CalloutException('ERP sync failed: ' + res.getStatusCode());
        }
    }
}
```

## Pattern 3: Batch Data Sync

Move large volumes of data between Salesforce and external systems. Used for nightly syncs, migration, data warehousing.

### Batch Callout

```apex
public class AccountSyncBatch implements Database.Batchable<SObject>, 
                                          Database.AllowsCallouts,
                                          Database.Stateful {
    
    private Integer successCount = 0;
    private Integer failureCount = 0;
    private List<String> errors = new List<String>();
    
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Name, BillingStreet, BillingCity, BillingState,
                   BillingPostalCode, BillingCountry, External_Id__c
            FROM Account
            WHERE Needs_Sync__c = true
            ORDER BY CreatedDate
        ]);
    }
    
    public void execute(Database.BatchableContext bc, List<Account> scope) {
        // Batch callouts — one per record due to response handling
        for (Account acc : scope) {
            try {
                HttpRequest req = new HttpRequest();
                req.setEndpoint('callout:ERP_System/api/customers/' + acc.External_Id__c);
                req.setMethod('PUT');
                req.setHeader('Content-Type', 'application/json');
                req.setBody(JSON.serialize(mapAccountToCustomer(acc)));
                
                Http http = new Http();
                HttpResponse res = http.send(req);
                
                if (res.getStatusCode() == 200) {
                    acc.Needs_Sync__c = false;
                    acc.Last_Sync_Date__c = Datetime.now();
                    acc.Sync_Status__c = 'Success';
                    successCount++;
                } else {
                    acc.Sync_Status__c = 'Failed';
                    acc.Sync_Error__c = res.getBody().left(255);
                    failureCount++;
                    errors.add(acc.Name + ': ' + res.getStatusCode());
                }
            } catch (Exception e) {
                acc.Sync_Status__c = 'Failed';
                acc.Sync_Error__c = e.getMessage().left(255);
                failureCount++;
                errors.add(acc.Name + ': ' + e.getMessage());
            }
        }
        
        update scope;
    }
    
    public void finish(Database.BatchableContext bc) {
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(new List<String>{ 'admin@example.com' });
        mail.setSubject('Account Sync Batch Complete');
        mail.setPlainTextBody(
            'Success: ' + successCount + '\n' +
            'Failures: ' + failureCount + '\n' +
            (errors.isEmpty() ? '' : 'Errors:\n' + String.join(errors, '\n'))
        );
        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
    }
    
    private Map<String, Object> mapAccountToCustomer(Account acc) {
        return new Map<String, Object>{
            'name' => acc.Name,
            'street' => acc.BillingStreet,
            'city' => acc.BillingCity,
            'state' => acc.BillingState,
            'zip' => acc.BillingPostalCode,
            'country' => acc.BillingCountry
        };
    }
}
```

## Pattern 4: Remote Call-In

External system calls Salesforce APIs. Used for CRM updates from ERP, partner portals, mobile apps.

### Custom REST API

```apex
@RestResource(urlMapping='/api/customers/*')
global with sharing class CustomerRestService {
    
    @HttpGet
    global static CustomerResponse getCustomer() {
        RestRequest req = RestContext.request;
        String externalId = req.requestURI.substringAfterLast('/');
        
        List<Account> accounts = [
            SELECT Id, Name, Industry, Phone, Website,
                   BillingStreet, BillingCity, BillingState
            FROM Account
            WHERE External_Id__c = :externalId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];
        
        if (accounts.isEmpty()) {
            RestContext.response.statusCode = 404;
            return new CustomerResponse('error', 'Customer not found');
        }
        
        Account acc = accounts[0];
        CustomerResponse resp = new CustomerResponse('success', null);
        resp.customerId = acc.Id;
        resp.name = acc.Name;
        resp.industry = acc.Industry;
        resp.phone = acc.Phone;
        return resp;
    }
    
    @HttpPost
    global static CustomerResponse createCustomer() {
        RestRequest req = RestContext.request;
        Map<String, Object> body = (Map<String, Object>) 
            JSON.deserializeUntyped(req.requestBody.toString());
        
        Account acc = new Account();
        acc.Name = (String) body.get('name');
        acc.Industry = (String) body.get('industry');
        acc.Phone = (String) body.get('phone');
        acc.External_Id__c = (String) body.get('externalId');
        
        try {
            insert acc;
            CustomerResponse resp = new CustomerResponse('success', 'Customer created');
            resp.customerId = acc.Id;
            RestContext.response.statusCode = 201;
            return resp;
        } catch (DmlException e) {
            RestContext.response.statusCode = 400;
            return new CustomerResponse('error', e.getDmlMessage(0));
        }
    }
    
    @HttpPatch
    global static CustomerResponse updateCustomer() {
        RestRequest req = RestContext.request;
        String externalId = req.requestURI.substringAfterLast('/');
        Map<String, Object> body = (Map<String, Object>)
            JSON.deserializeUntyped(req.requestBody.toString());
        
        List<Account> accounts = [
            SELECT Id FROM Account
            WHERE External_Id__c = :externalId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];
        
        if (accounts.isEmpty()) {
            RestContext.response.statusCode = 404;
            return new CustomerResponse('error', 'Customer not found');
        }
        
        Account acc = accounts[0];
        if (body.containsKey('name')) acc.Name = (String) body.get('name');
        if (body.containsKey('phone')) acc.Phone = (String) body.get('phone');
        if (body.containsKey('industry')) acc.Industry = (String) body.get('industry');
        
        try {
            update acc;
            return new CustomerResponse('success', 'Customer updated');
        } catch (DmlException e) {
            RestContext.response.statusCode = 400;
            return new CustomerResponse('error', e.getDmlMessage(0));
        }
    }
    
    global class CustomerResponse {
        public String status;
        public String message;
        public Id customerId;
        public String name;
        public String industry;
        public String phone;
        
        public CustomerResponse(String status, String message) {
            this.status = status;
            this.message = message;
        }
    }
}
```

## Pattern 5: UI Update Based on Data Changes

Use platform events or Change Data Capture (CDC) to push changes to listening systems.

### Outbound Messages (Workflow)

Configure in Setup: Workflow → Outbound Message → sends SOAP message on field change.

### Change Data Capture

```apex
// Subscribe to Account changes via Apex trigger on change event
trigger AccountChangeEventTrigger on AccountChangeEvent (after insert) {
    for (AccountChangeEvent event : Trigger.New) {
        EventBus.ChangeEventHeader header = event.ChangeEventHeader;
        
        if (header.getChangeType() == 'UPDATE') {
            List<String> changedFields = header.getChangedFields();
            List<String> recordIds = header.getRecordIds();
            // Process changes
        }
    }
}
```

## Pattern 6: Data Virtualization

Access external data without storing it in Salesforce using External Objects and Salesforce Connect.

```
Setup → External Data Sources → Configure OData or custom adapter
→ External Objects auto-created → query like standard objects
```

```apex
// Query external object (read-only by default)
List<SAP_Order__x> orders = [
    SELECT ExternalId, OrderDate__c, TotalAmount__c
    FROM SAP_Order__x
    WHERE CustomerNumber__c = :accountExternalId
];
```

## Named Credentials

> **Best Practice**: Always use Named Credentials for callouts. Never hardcode URLs or credentials.

### Named Credential Setup

```
Setup → Named Credentials → New
- Label: External Service
- URL: https://api.external-service.com
- Identity Type: Named Principal or Per User
- Authentication Protocol: OAuth 2.0 / Password / JWT / Custom
```

### Usage in Code

```apex
// Instead of hardcoded URL + manual auth:
// ❌ req.setEndpoint('https://api.example.com/data');
// ❌ req.setHeader('Authorization', 'Bearer ' + token);

// ✅ Use Named Credential
req.setEndpoint('callout:External_Service/api/data');
// Authentication is handled automatically
```

### External Credentials (New Model)

```
Setup → External Credentials → New
- Authentication Protocol: OAuth 2.0 Client Credentials
- Scopes, parameters, custom headers

Setup → Named Credentials (New) → Link to External Credential
- URL + credential binding
```

## Error Handling and Retry

```apex
public with sharing class ResilientCallout {
    
    private static final Integer MAX_RETRIES = 3;
    private static final Integer BACKOFF_MS = 1000;
    
    public static HttpResponse callWithRetry(HttpRequest req) {
        Integer attempt = 0;
        HttpResponse lastResponse;
        
        while (attempt < MAX_RETRIES) {
            try {
                Http http = new Http();
                lastResponse = http.send(req);
                
                Integer status = lastResponse.getStatusCode();
                if (status >= 200 && status < 300) {
                    return lastResponse;
                }
                
                // Retry on server errors (5xx) only
                if (status < 500) {
                    return lastResponse; // Client error — don't retry
                }
                
            } catch (CalloutException e) {
                if (attempt == MAX_RETRIES - 1) throw e;
            }
            
            attempt++;
        }
        
        return lastResponse;
    }
}
```

## Platform Events

```apex
// Define: Setup → Platform Events → New → Order_Event__e
// Fields: Order_Id__c, Status__c, Amount__c

// Publish
Order_Event__e evt = new Order_Event__e(
    Order_Id__c = 'ORD-001',
    Status__c = 'Confirmed',
    Amount__c = 5000.00
);
Database.SaveResult sr = EventBus.publish(evt);

// Subscribe (Apex trigger)
trigger OrderEventTrigger on Order_Event__e (after insert) {
    List<Order__c> ordersToUpdate = new List<Order__c>();
    
    for (Order_Event__e evt : Trigger.New) {
        ordersToUpdate.add(new Order__c(
            External_Order_Id__c = evt.Order_Id__c,
            Status__c = evt.Status__c,
            Total__c = evt.Amount__c
        ));
    }
    
    upsert ordersToUpdate External_Order_Id__c;
}
```

## Governor Limits for Integration

| Limit | Value |
|---|---|
| Callouts per transaction (sync) | 100 |
| Total callout time per transaction | 120 seconds |
| Maximum callout timeout | 120 seconds |
| Callout request/response size | 12 MB (sync), 12 MB (async) |
| Platform events published per transaction | 150 |
| Platform events published per hour | 250,000 (standard) |

## Choosing a Pattern

| Requirement | Recommended Pattern |
|---|---|
| Real-time lookup (e.g., address validation) | Request-Reply |
| Trigger notification to external system | Fire and Forget + @future |
| Nightly data sync of 100K+ records | Batch Data Sync |
| External portal creating SF records | Remote Call-In (REST API) |
| Real-time sync to data warehouse | Change Data Capture / Platform Events |
| Display external data in SF without storage | Data Virtualization |
| ERP order status pushed into Salesforce | Platform Events |

---

## Further Reading

- [Salesforce Integration Patterns](https://developer.salesforce.com/docs/atlas.en-us.integration_patterns_and_practices.meta/integration_patterns_and_practices/)
- [Platform Events Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.platform_events.meta/platform_events/)
- [Named Credentials](https://help.salesforce.com/s/articleView?id=sf.named_credentials_about.htm)
