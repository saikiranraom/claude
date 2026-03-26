# Apex Best Practices

## Table of Contents
- [Bulkification](#bulkification)
- [Trigger Framework Pattern](#trigger-framework-pattern)
- [Service Layer Pattern](#service-layer-pattern)
- [Selector Pattern](#selector-pattern)
- [Security Enforcement](#security-enforcement)
- [Error Handling and Logging](#error-handling-and-logging)
- [Naming Conventions](#naming-conventions)
- [Performance Optimization](#performance-optimization)
- [Common Anti-Patterns](#common-anti-patterns)

---

## Bulkification

**The #1 rule of Apex development**: all code must handle batches of up to 200 records.

### The Collect → Query → Map → Process → DML Pattern

```apex
public with sharing class ContactService {
    
    public static void updateContactAccountInfo(List<Contact> contacts) {
        // 1. COLLECT: Gather all related IDs
        Set<Id> accountIds = new Set<Id>();
        for (Contact c : contacts) {
            if (c.AccountId != null) {
                accountIds.add(c.AccountId);
            }
        }
        
        if (accountIds.isEmpty()) return; // Early exit
        
        // 2. QUERY: Single query outside the loop
        Map<Id, Account> accountMap = new Map<Id, Account>(
            [SELECT Id, Name, Industry, BillingCity 
             FROM Account 
             WHERE Id IN :accountIds 
             WITH SECURITY_ENFORCED]
        );
        
        // 3. MAP + PROCESS: Use Map for O(1) lookups
        List<Contact> contactsToUpdate = new List<Contact>();
        for (Contact c : contacts) {
            Account parentAccount = accountMap.get(c.AccountId);
            if (parentAccount != null) {
                c.Account_Industry__c = parentAccount.Industry;
                c.MailingCity = parentAccount.BillingCity;
                contactsToUpdate.add(c);
            }
        }
        
        // 4. DML: Single DML operation
        if (!contactsToUpdate.isEmpty()) {
            update contactsToUpdate;
        }
    }
}
```

### Avoid SOQL/DML in Loops

```apex
// ❌ ANTI-PATTERN: SOQL in loop
for (Contact c : Trigger.new) {
    Account a = [SELECT Name FROM Account WHERE Id = :c.AccountId]; // Hits 100 limit
    c.Description = a.Name;
}

// ❌ ANTI-PATTERN: DML in loop
for (Contact c : Trigger.new) {
    Task t = new Task(WhoId = c.Id, Subject = 'Follow Up');
    insert t; // Hits 150 limit
}

// ✅ CORRECT: Collect and batch
List<Task> tasksToInsert = new List<Task>();
for (Contact c : Trigger.new) {
    tasksToInsert.add(new Task(WhoId = c.Id, Subject = 'Follow Up'));
}
if (!tasksToInsert.isEmpty()) {
    insert tasksToInsert;
}
```

## Trigger Framework Pattern

Never put business logic in trigger files. Use a handler pattern.

### Base Handler

```apex
public virtual class TriggerHandler {
    
    @TestVisible
    private static Set<String> bypassedHandlers = new Set<String>();
    
    public void run() {
        String handlerName = String.valueOf(this).split(':')[0];
        if (bypassedHandlers.contains(handlerName)) return;
        
        switch on Trigger.operationType {
            when BEFORE_INSERT  { this.beforeInsert(Trigger.new); }
            when BEFORE_UPDATE  { this.beforeUpdate(Trigger.new, Trigger.oldMap); }
            when BEFORE_DELETE  { this.beforeDelete(Trigger.old, Trigger.oldMap); }
            when AFTER_INSERT   { this.afterInsert(Trigger.new, Trigger.newMap); }
            when AFTER_UPDATE   { this.afterUpdate(Trigger.new, Trigger.newMap, Trigger.oldMap); }
            when AFTER_DELETE   { this.afterDelete(Trigger.old, Trigger.oldMap); }
            when AFTER_UNDELETE { this.afterUndelete(Trigger.new, Trigger.newMap); }
        }
    }
    
    // Override in subclass
    protected virtual void beforeInsert(List<SObject> newRecords) {}
    protected virtual void beforeUpdate(List<SObject> newRecords, Map<Id, SObject> oldMap) {}
    protected virtual void beforeDelete(List<SObject> oldRecords, Map<Id, SObject> oldMap) {}
    protected virtual void afterInsert(List<SObject> newRecords, Map<Id, SObject> newMap) {}
    protected virtual void afterUpdate(List<SObject> newRecords, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {}
    protected virtual void afterDelete(List<SObject> oldRecords, Map<Id, SObject> oldMap) {}
    protected virtual void afterUndelete(List<SObject> newRecords, Map<Id, SObject> newMap) {}
    
    // Bypass mechanism for data loads / integrations
    public static void bypass(String handlerName) {
        bypassedHandlers.add(handlerName);
    }
    
    public static void clearBypass(String handlerName) {
        bypassedHandlers.remove(handlerName);
    }
    
    public static void clearAllBypasses() {
        bypassedHandlers.clear();
    }
}
```

### Concrete Handler

```apex
public with sharing class AccountTriggerHandler extends TriggerHandler {
    
    protected override void beforeInsert(List<SObject> newRecords) {
        List<Account> accounts = (List<Account>) newRecords;
        setDefaultIndustry(accounts);
        validateBillingAddress(accounts);
    }
    
    protected override void afterUpdate(List<SObject> newRecords, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {
        List<Account> accounts = (List<Account>) newRecords;
        Map<Id, Account> oldAccountMap = (Map<Id, Account>) oldMap;
        
        List<Account> nameChangedAccounts = new List<Account>();
        for (Account acc : accounts) {
            Account oldAcc = oldAccountMap.get(acc.Id);
            if (acc.Name != oldAcc.Name) {
                nameChangedAccounts.add(acc);
            }
        }
        
        if (!nameChangedAccounts.isEmpty()) {
            AccountService.syncNameToContacts(nameChangedAccounts);
        }
    }
    
    private void setDefaultIndustry(List<Account> accounts) {
        for (Account acc : accounts) {
            if (String.isBlank(acc.Industry)) {
                acc.Industry = 'Other';
            }
        }
    }
    
    private void validateBillingAddress(List<Account> accounts) {
        for (Account acc : accounts) {
            if (acc.Type == 'Customer' && String.isBlank(acc.BillingStreet)) {
                acc.addError('Billing street is required for Customer accounts.');
            }
        }
    }
}
```

### Trigger File (Thin)

```apex
trigger AccountTrigger on Account (
    before insert, before update, before delete,
    after insert, after update, after delete, after undelete
) {
    new AccountTriggerHandler().run();
}
```

## Service Layer Pattern

Service classes contain reusable business logic, called by triggers, LWC controllers, Flows, and APIs.

```apex
public with sharing class AccountService {
    
    /**
     * Syncs parent Account name changes to child Contact descriptions.
     * Called from AccountTriggerHandler.afterUpdate().
     */
    public static void syncNameToContacts(List<Account> renamedAccounts) {
        Set<Id> accountIds = new Set<Id>();
        Map<Id, String> accountNameMap = new Map<Id, String>();
        
        for (Account acc : renamedAccounts) {
            accountIds.add(acc.Id);
            accountNameMap.put(acc.Id, acc.Name);
        }
        
        List<Contact> contactsToUpdate = new List<Contact>();
        for (Contact c : [
            SELECT Id, AccountId, Description 
            FROM Contact 
            WHERE AccountId IN :accountIds 
            WITH SECURITY_ENFORCED
        ]) {
            c.Description = 'Account: ' + accountNameMap.get(c.AccountId);
            contactsToUpdate.add(c);
        }
        
        if (!contactsToUpdate.isEmpty()) {
            SObjectAccessDecision decision = Security.stripInaccessible(
                AccessType.UPDATABLE, contactsToUpdate
            );
            update decision.getRecords();
        }
    }
}
```

## Selector Pattern

Centralize all SOQL queries for an object in a "Selector" class:

```apex
public inherited sharing class AccountSelector {
    
    public static List<Account> selectById(Set<Id> ids) {
        return [
            SELECT Id, Name, Industry, AnnualRevenue, BillingCity, OwnerId
            FROM Account
            WHERE Id IN :ids
            WITH SECURITY_ENFORCED
        ];
    }
    
    public static List<Account> selectByIndustry(String industry) {
        return [
            SELECT Id, Name, Industry, AnnualRevenue
            FROM Account
            WHERE Industry = :industry
            WITH SECURITY_ENFORCED
            ORDER BY Name
        ];
    }
    
    public static List<Account> selectWithContacts(Set<Id> ids) {
        return [
            SELECT Id, Name,
                   (SELECT Id, FirstName, LastName, Email FROM Contacts)
            FROM Account
            WHERE Id IN :ids
            WITH SECURITY_ENFORCED
        ];
    }
    
    public static Map<Id, Account> selectMapById(Set<Id> ids) {
        return new Map<Id, Account>(selectById(ids));
    }
}
```

> **Best Practice:** Using `inherited sharing` on selectors means they inherit the sharing context of the caller. If called from a `with sharing` service, they respect sharing. If called from `without sharing`, they see all records. This makes selectors reusable across different security contexts.

## Security Enforcement

### SOQL: WITH SECURITY_ENFORCED

```apex
// Throws System.QueryException if user lacks field-level access
List<Account> accounts = [
    SELECT Id, Name, AnnualRevenue 
    FROM Account 
    WITH SECURITY_ENFORCED
];
```

### stripInaccessible (Preferred for DML)

```apex
// Strip fields user can't read
List<Account> accounts = [SELECT Id, Name, AnnualRevenue FROM Account];
SObjectAccessDecision decision = Security.stripInaccessible(AccessType.READABLE, accounts);
List<Account> safe = decision.getRecords();
// safe.AnnualRevenue will be null if user lacks FLS

// Strip fields user can't create before insert
SObjectAccessDecision insertDecision = Security.stripInaccessible(AccessType.CREATABLE, newRecords);
insert insertDecision.getRecords();

// Strip fields user can't update before update
SObjectAccessDecision updateDecision = Security.stripInaccessible(AccessType.UPDATABLE, recordsToUpdate);
update updateDecision.getRecords();
```

### USER_MODE for Dynamic SOQL (API v57.0+)

```apex
// Enforces CRUD, FLS, and sharing for the running user
List<Account> accounts = Database.query(
    'SELECT Id, Name, AnnualRevenue FROM Account WHERE Industry = :ind',
    new Map<String, Object>{'ind' => 'Technology'},
    AccessLevel.USER_MODE
);
```

## Error Handling and Logging

### Structured Error Handling

```apex
public with sharing class IntegrationService {
    
    public static HttpResponse callExternalAPI(String endpoint, String body) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(body);
        req.setTimeout(30000);
        
        Http http = new Http();
        HttpResponse res;
        
        try {
            res = http.send(req);
        } catch (CalloutException e) {
            logError('Callout failed', endpoint, e);
            throw new IntegrationException('External service unavailable: ' + e.getMessage(), e);
        }
        
        if (res.getStatusCode() < 200 || res.getStatusCode() >= 300) {
            logError('Non-success response: ' + res.getStatusCode(), endpoint, null);
            throw new IntegrationException(
                'External service returned ' + res.getStatusCode() + ': ' + res.getBody()
            );
        }
        
        return res;
    }
    
    private static void logError(String message, String context, Exception e) {
        // Log to a custom object or platform event for observability
        Integration_Log__c log = new Integration_Log__c(
            Message__c = message.left(255),
            Context__c = context,
            Stack_Trace__c = e != null ? e.getStackTraceString().left(32000) : null,
            Timestamp__c = DateTime.now()
        );
        // Use Database.insert to avoid affecting the caller's transaction
        Database.insert(log, false);
    }
    
    public class IntegrationException extends Exception {}
}
```

### addError for Trigger Validation

```apex
// In before-trigger handler: Add errors to specific records
for (Account acc : accounts) {
    if (acc.AnnualRevenue != null && acc.AnnualRevenue < 0) {
        acc.AnnualRevenue.addError('Annual Revenue cannot be negative.');
    }
}

// Add error to the whole record
for (Lead lead : leads) {
    if (String.isBlank(lead.Email) && String.isBlank(lead.Phone)) {
        lead.addError('At least one of Email or Phone is required.');
    }
}
```

## Naming Conventions

| Element | Convention | Example |
|---|---|---|
| Apex Class | PascalCase, descriptive | `AccountService`, `OrderTriggerHandler` |
| Apex Test Class | ClassName + `Test` | `AccountServiceTest` |
| Apex Trigger | ObjectName + `Trigger` | `AccountTrigger` |
| Method | camelCase, verb-first | `getAccountById()`, `validateOrder()` |
| Variable | camelCase | `accountMap`, `isActive` |
| Constant | SCREAMING_SNAKE_CASE | `MAX_BATCH_SIZE`, `DEFAULT_STATUS` |
| Interface | PascalCase, adjective/noun | `Notifiable`, `PaymentProcessor` |
| Enum | PascalCase, singular values | `Season { SPRING, SUMMER }` |
| Custom Exception | PascalCase + `Exception` | `OrderProcessingException` |
| Batch Class | Descriptive + `Batch` | `AccountCleanupBatch` |
| Queueable Class | Descriptive + `Job` or `Queueable` | `OrderSyncJob` |
| Scheduler Class | Descriptive + `Scheduler` | `NightlyCleanupScheduler` |
| Selector Class | ObjectName + `Selector` | `AccountSelector` |
| Test Data Factory | `TestDataFactory` or object-specific | `TestDataFactory` |

## Performance Optimization

### Use Maps Instead of Nested Loops

```apex
// ❌ O(n²) — scans all accounts for every contact
for (Contact c : contacts) {
    for (Account a : accounts) {
        if (a.Id == c.AccountId) {
            // Process
        }
    }
}

// ✅ O(n) — Map lookup
Map<Id, Account> accMap = new Map<Id, Account>(accounts);
for (Contact c : contacts) {
    Account a = accMap.get(c.AccountId);
    if (a != null) {
        // Process
    }
}
```

### SOQL FOR Loops for Large Datasets

```apex
// ✅ Processes 200 records at a time — keeps heap low
for (List<Account> chunk : [SELECT Id, Name FROM Account WHERE Industry = 'Technology']) {
    // Each chunk has up to 200 records
    processChunk(chunk);
}
```

### Lazy Loading and Caching

```apex
public with sharing class ConfigService {
    private static Map<String, String> configCache;
    
    public static String getConfig(String key) {
        if (configCache == null) {
            configCache = new Map<String, String>();
            for (App_Config__mdt config : App_Config__mdt.getAll().values()) {
                configCache.put(config.DeveloperName, config.Value__c);
            }
        }
        return configCache.get(key);
    }
}
```

## Common Anti-Patterns

| Anti-Pattern | Why It's Bad | Better Approach |
|---|---|---|
| SOQL in loops | 100 query limit | Collect IDs → query once → use Map |
| DML in loops | 150 DML limit | Collect records → single DML |
| `without sharing` by default | Security bypass | `with sharing` always, `without sharing` with justification |
| No FLS enforcement | Data exposure, AppExchange rejection | `WITH SECURITY_ENFORCED` or `stripInaccessible()` |
| Logic in trigger files | Untestable, unmaintainable | Trigger handler framework |
| Hard-coded IDs | Break in sandboxes | Custom Metadata, Custom Labels, or queries |
| `SeeAllData=true` | Non-deterministic tests | Create test data in `@TestSetup` |
| Empty catch blocks | Silent failures | Log errors, re-throw or handle |
| No assertions in tests | Tests prove nothing | `System.assertEquals()` for every test path |
| `System.debug` as logging | Lost in production | Custom log object or Platform Event |
| Mixed concerns in one class | Hard to test, reuse, maintain | Separate service, selector, domain layers |

---

## Further Reading

- [Apex Design Patterns](https://developer.salesforce.com/wiki/apex_design_patterns)
- [Trigger Frameworks and Best Practices](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_triggers_bestpractices.htm)
- [Apex Enterprise Patterns (GitHub)](https://github.com/apex-enterprise-patterns)
- [CRUD and FLS Enforcement](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_security_sharing_chapter.htm)
