# Apex Fundamentals

## Table of Contents
- [Overview](#overview)
- [Language Basics](#language-basics)
- [Data Types](#data-types)
- [Collections](#collections)
- [Control Flow](#control-flow)
- [Classes and Interfaces](#classes-and-interfaces)
- [Database Operations (DML)](#database-operations-dml)
- [SOQL in Apex](#soql-in-apex)
- [Triggers](#triggers)
- [Asynchronous Apex](#asynchronous-apex)
- [Exception Handling](#exception-handling)
- [Annotations](#annotations)
- [Enums](#enums)
- [Working with SObjects Dynamically](#working-with-sobjects-dynamically)

---

## Overview

**Apex** is Salesforce's proprietary, strongly-typed, object-oriented programming language. It runs on Salesforce servers (not client-side) and is syntactically similar to Java. Apex code is compiled, stored as metadata, and executed in the Salesforce runtime.

### Key Characteristics
- **Strongly typed**: All variables must have a declared type
- **Object-oriented**: Classes, interfaces, inheritance, polymorphism
- **Tenant-safe**: Runs in a multi-tenant environment with governor limits
- **Integrated with data**: Direct SOQL/DML in code (`[SELECT ...]`, `insert records`)
- **Versioned**: Each class has an API version; behavior can vary by version
- **Case-insensitive**: `Account`, `account`, and `ACCOUNT` are identical

### When to Use Apex
- Complex business logic that exceeds Flow capabilities
- Trigger handlers for record-level automation
- Custom REST/SOAP API endpoints
- Batch processing of large datasets
- Integration callouts to external systems
- Custom Lightning component controllers (`@AuraEnabled`)

## Language Basics

### Variables and Constants

```apex
// Variable declaration
String accountName = 'Acme Corporation';
Integer count = 42;
Decimal price = 99.99;
Boolean isActive = true;
Date startDate = Date.today();
DateTime now = DateTime.now();
Id recordId = '001000000000001AAA';

// Constants (final)
final String API_VERSION = 'v60.0';
final Integer MAX_RETRIES = 3;

// Null handling
String value = null;
Boolean isNull = (value == null);  // true
String safe = value ?? 'default';  // 'default' (null coalescing, API v60.0+)
```

### Operators

```apex
// Arithmetic
Integer result = 10 + 5;     // 15
Integer mod = 10;
mod++;                         // 11

// Comparison
Boolean eq = (a == b);        // equals (null-safe)
Boolean neq = (a != b);      // not equals
Boolean gt = (a > b);        // greater than

// Logical
Boolean both = (a && b);     // AND
Boolean either = (a || b);   // OR
Boolean nope = !a;           // NOT

// String
String full = 'Hello' + ' ' + 'World'; // Concatenation
Boolean has = full.contains('World');    // true

// Safe navigation operator (avoid null pointer)
String city = account?.BillingCity;     // Returns null instead of NPE
Integer len = account?.Name?.length();  // Chained safe navigation

// Ternary
String status = isActive ? 'Active' : 'Inactive';
```

## Data Types

### Primitive Types

| Type | Description | Example |
|---|---|---|
| `Boolean` | true/false | `Boolean isActive = true;` |
| `Integer` | 32-bit whole number | `Integer count = 42;` |
| `Long` | 64-bit whole number | `Long bigNum = 2147483648L;` |
| `Double` | 64-bit floating point | `Double pi = 3.14159;` |
| `Decimal` | Arbitrary precision (use for currency) | `Decimal price = 99.99;` |
| `String` | Text | `String name = 'Acme';` |
| `Date` | Date without time | `Date d = Date.today();` |
| `DateTime` | Date with time | `DateTime dt = DateTime.now();` |
| `Time` | Time without date | `Time t = Time.newInstance(14, 30, 0, 0);` |
| `Id` | 18-character Salesforce ID | `Id accId = '001...';` |
| `Blob` | Binary data | `Blob b = Blob.valueOf('text');` |

### SObject Types

```apex
// Concrete SObject
Account acc = new Account(Name = 'Acme Corp', Industry = 'Technology');

// Generic SObject
SObject record = new Account(Name = 'Generic');
String name = (String) record.get('Name');  // Dynamic field access

// Casting
Account typedAcc = (Account) record;
```

## Collections

### List (Ordered, Allows Duplicates)

```apex
// Declaration
List<String> names = new List<String>();
List<Account> accounts = new List<Account>();

// Initialization
List<String> fruits = new List<String>{'Apple', 'Banana', 'Cherry'};

// Operations
names.add('Alice');
names.add('Bob');
names.add(0, 'Zara');          // Insert at index 0
String first = names[0];       // 'Zara'
Integer size = names.size();   // 3
names.remove(0);               // Remove at index
Boolean has = names.contains('Alice');
names.sort();                  // Alphabetical sort

// SOQL returns a List
List<Account> accs = [SELECT Id, Name FROM Account LIMIT 10];
```

### Set (Unordered, No Duplicates)

```apex
// Declaration
Set<Id> accountIds = new Set<Id>();
Set<String> uniqueNames = new Set<String>{'Alice', 'Bob', 'Alice'}; // Size = 2

// Operations
accountIds.add('001000000000001AAA');
accountIds.addAll(moreIds);          // Add all from another collection
Boolean has = accountIds.contains('001000000000001AAA');
accountIds.remove('001000000000001AAA');
Integer size = accountIds.size();

// Common pattern: collect IDs from records
Set<Id> parentIds = new Set<Id>();
for (Contact c : contacts) {
    if (c.AccountId != null) {
        parentIds.add(c.AccountId);
    }
}
```

### Map (Key-Value Pairs)

```apex
// Declaration
Map<Id, Account> accountMap = new Map<Id, Account>();
Map<String, Integer> nameToCount = new Map<String, Integer>();

// Direct construction from SOQL (Id → SObject)
Map<Id, Account> accMap = new Map<Id, Account>(
    [SELECT Id, Name, Industry FROM Account WHERE Industry = 'Technology']
);

// Operations
accountMap.put(acc.Id, acc);
Account retrieved = accountMap.get(someId);  // Returns null if not found
Boolean exists = accountMap.containsKey(someId);
Set<Id> allKeys = accountMap.keySet();
List<Account> allValues = accountMap.values();
Integer size = accountMap.size();

// Common pattern: lookup by field value (not Id)
Map<String, Account> accountsByExtId = new Map<String, Account>();
for (Account a : [SELECT Id, External_Id__c FROM Account WHERE External_Id__c != null]) {
    accountsByExtId.put(a.External_Id__c, a);
}
```

## Control Flow

### Conditional Statements

```apex
// if-else
if (amount > 100000) {
    tier = 'Enterprise';
} else if (amount > 25000) {
    tier = 'Mid-Market';
} else {
    tier = 'SMB';
}

// switch statement (API v45.0+)
switch on account.Industry {
    when 'Technology' {
        category = 'Tech';
    }
    when 'Finance', 'Banking' {
        category = 'Financial Services';
    }
    when null {
        category = 'Unknown';
    }
    when else {
        category = 'Other';
    }
}

// switch on SObject type
switch on record {
    when Account a {
        System.debug('Account: ' + a.Name);
    }
    when Contact c {
        System.debug('Contact: ' + c.LastName);
    }
    when null {
        System.debug('Null record');
    }
    when else {
        System.debug('Other type');
    }
}
```

### Loops

```apex
// for loop
for (Integer i = 0; i < 10; i++) {
    System.debug(i);
}

// for-each loop (preferred for collections)
for (Account acc : accounts) {
    System.debug(acc.Name);
}

// SOQL for loop (memory-efficient for large queries)
for (List<Account> chunk : [SELECT Id, Name FROM Account]) {
    // Each chunk has up to 200 records
    // Entire query result is NOT loaded into heap at once
    processAccounts(chunk);
}

// while loop
Integer attempts = 0;
while (attempts < MAX_RETRIES) {
    // Try operations...
    attempts++;
}

// do-while loop
do {
    // Process...
} while (condition);
```

## Classes and Interfaces

### Class Structure

```apex
public with sharing class AccountService {
    
    // Constants
    private static final String DEFAULT_INDUSTRY = 'Other';
    
    // Instance variables
    private Map<Id, Account> accountCache;
    
    // Constructor
    public AccountService() {
        this.accountCache = new Map<Id, Account>();
    }
    
    // Public method
    public List<Account> getAccountsByIndustry(String industry) {
        return [
            SELECT Id, Name, Industry, AnnualRevenue
            FROM Account
            WHERE Industry = :industry
            WITH SECURITY_ENFORCED
            ORDER BY Name
        ];
    }
    
    // Static method
    public static Account createAccount(String name, String industry) {
        Account acc = new Account(
            Name = name,
            Industry = String.isNotBlank(industry) ? industry : DEFAULT_INDUSTRY
        );
        insert acc;
        return acc;
    }
    
    // Private helper
    private void cacheAccounts(List<Account> accounts) {
        for (Account a : accounts) {
            this.accountCache.put(a.Id, a);
        }
    }
}
```

### Interfaces

```apex
// Interface definition
public interface Notifiable {
    void sendNotification(Id recipientId, String message);
    Boolean isEnabled();
}

// Implementation
public with sharing class EmailNotifier implements Notifiable {
    public void sendNotification(Id recipientId, String message) {
        // Email sending logic
    }
    
    public Boolean isEnabled() {
        return true;
    }
}
```

### Inheritance

```apex
// Abstract base class
public abstract class BaseTriggerHandler {
    public void run() {
        if (Trigger.isBefore && Trigger.isInsert) beforeInsert(Trigger.new);
        if (Trigger.isBefore && Trigger.isUpdate) beforeUpdate(Trigger.new, Trigger.oldMap);
        if (Trigger.isAfter && Trigger.isInsert) afterInsert(Trigger.new);
        if (Trigger.isAfter && Trigger.isUpdate) afterUpdate(Trigger.new, Trigger.oldMap);
    }
    
    protected virtual void beforeInsert(List<SObject> newRecords) {}
    protected virtual void beforeUpdate(List<SObject> newRecords, Map<Id, SObject> oldMap) {}
    protected virtual void afterInsert(List<SObject> newRecords) {}
    protected virtual void afterUpdate(List<SObject> newRecords, Map<Id, SObject> oldMap) {}
}

// Concrete implementation
public with sharing class AccountTriggerHandler extends BaseTriggerHandler {
    protected override void beforeInsert(List<SObject> newRecords) {
        List<Account> accounts = (List<Account>) newRecords;
        for (Account acc : accounts) {
            if (String.isBlank(acc.Industry)) {
                acc.Industry = 'Other';
            }
        }
    }
}
```

### Inner Classes

```apex
public with sharing class OrderService {
    
    public List<OrderSummary> getOrderSummaries(Set<Id> accountIds) {
        List<OrderSummary> summaries = new List<OrderSummary>();
        // Build summaries...
        return summaries;
    }
    
    // Inner class (public for visibility outside)
    public class OrderSummary {
        @AuraEnabled public Id accountId;
        @AuraEnabled public String accountName;
        @AuraEnabled public Decimal totalAmount;
        @AuraEnabled public Integer orderCount;
    }
}
```

## Database Operations (DML)

### Standard DML

```apex
// Insert
Account acc = new Account(Name = 'New Account');
insert acc; // acc.Id is now populated

// Update
acc.Industry = 'Technology';
update acc;

// Upsert (insert or update based on Id or External ID)
upsert acc; // Uses Id by default
upsert acc External_Id__c; // Uses external ID field for matching

// Delete
delete acc; // Moves to Recycle Bin

// Undelete
undelete acc; // Restores from Recycle Bin

// Merge (up to 3 records)
Account master = accounts[0];
Account duplicate = accounts[1];
merge master duplicate; // Reparents child records
```

### Database Class Methods (Partial Success)

```apex
// Allow partial success
Database.SaveResult[] results = Database.insert(records, false);
for (Database.SaveResult sr : results) {
    if (sr.isSuccess()) {
        System.debug('Inserted: ' + sr.getId());
    } else {
        for (Database.Error err : sr.getErrors()) {
            System.debug('Error: ' + err.getStatusCode() + ': ' + err.getMessage());
            System.debug('Fields: ' + err.getFields());
        }
    }
}

// Upsert with external ID
Database.UpsertResult[] uResults = Database.upsert(records, Schema.Account.External_Id__c, false);

// Delete
Database.DeleteResult[] dResults = Database.delete(recordIds, false);
```

## SOQL in Apex

### Inline SOQL

```apex
// Basic query
List<Account> accounts = [SELECT Id, Name FROM Account WHERE Industry = 'Technology'];

// Bind variables (always use for user input — prevents SOQL injection)
String industry = userInput;
List<Account> accounts = [SELECT Id, Name FROM Account WHERE Industry = :industry];

// Relationship query (parent fields)
List<Contact> contacts = [
    SELECT Id, FirstName, LastName, Account.Name, Account.Industry
    FROM Contact
    WHERE Account.Industry = 'Technology'
    WITH SECURITY_ENFORCED
];

// Subquery (child records)
List<Account> accountsWithContacts = [
    SELECT Id, Name, 
           (SELECT Id, FirstName, LastName FROM Contacts WHERE IsActive__c = true)
    FROM Account
    WHERE Id IN :accountIds
    WITH SECURITY_ENFORCED
];

// Aggregate query
List<AggregateResult> results = [
    SELECT Industry, COUNT(Id) cnt, SUM(AnnualRevenue) totalRevenue
    FROM Account
    WHERE Industry != null
    GROUP BY Industry
    HAVING COUNT(Id) > 5
];
for (AggregateResult ar : results) {
    String industry2 = (String) ar.get('Industry');
    Integer count = (Integer) ar.get('cnt');
    Decimal revenue = (Decimal) ar.get('totalRevenue');
}

// Dynamic SOQL (use with caution — always bind variables)
String objectName = 'Account';
String query = 'SELECT Id, Name FROM ' + String.escapeSingleQuotes(objectName) 
               + ' WHERE Industry = :industryParam';
// Use Database.query with bind variables map for security
Map<String, Object> bindMap = new Map<String, Object>{'industryParam' => 'Technology'};
List<Account> results2 = Database.queryWithBinds(query, bindMap, AccessLevel.USER_MODE);
```

## Triggers

### Trigger Syntax

```apex
trigger AccountTrigger on Account (before insert, before update, after insert, after update, before delete, after delete, after undelete) {
    // Delegate to handler — NEVER put logic here
    new AccountTriggerHandler().run();
}
```

### Trigger Context Variables

| Variable | Type | Description |
|---|---|---|
| `Trigger.new` | `List<SObject>` | New records (insert, update, undelete) |
| `Trigger.old` | `List<SObject>` | Old records (update, delete) |
| `Trigger.newMap` | `Map<Id, SObject>` | New records by Id (after triggers, update) |
| `Trigger.oldMap` | `Map<Id, SObject>` | Old records by Id (update, delete) |
| `Trigger.isBefore` | `Boolean` | Before trigger context |
| `Trigger.isAfter` | `Boolean` | After trigger context |
| `Trigger.isInsert` | `Boolean` | Insert operation |
| `Trigger.isUpdate` | `Boolean` | Update operation |
| `Trigger.isDelete` | `Boolean` | Delete operation |
| `Trigger.isUndelete` | `Boolean` | Undelete operation |
| `Trigger.size` | `Integer` | Total records in trigger batch |
| `Trigger.operationType` | `System.TriggerOperation` | Enum of operation type |

### Before vs. After Triggers

| Aspect | Before | After |
|---|---|---|
| Record state | Not yet saved | Saved (has Id on insert) |
| Direct field modification | Yes (no DML needed) | No (must query + update) |
| Trigger.newMap available | Only on updates | Always |
| Use case | Validation, field defaulting | Related record operations, async calls |

## Asynchronous Apex

### @future Methods

```apex
public with sharing class AccountCalloutService {
    
    @future(callout=true)
    public static void syncAccountToExternal(Set<Id> accountIds) {
        List<Account> accounts = [
            SELECT Id, Name, Industry FROM Account 
            WHERE Id IN :accountIds WITH SECURITY_ENFORCED
        ];
        // Make HTTP callout
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:External_System/api/accounts');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(JSON.serialize(accounts));
        
        Http http = new Http();
        HttpResponse res = http.send(req);
    }
}
```

### Queueable Apex

```apex
public with sharing class OrderProcessingJob implements Queueable, Database.AllowsCallouts {
    private List<Id> orderIds;
    
    public OrderProcessingJob(List<Id> orderIds) {
        this.orderIds = orderIds;
    }
    
    public void execute(QueueableContext context) {
        List<Order> orders = [SELECT Id, Status FROM Order WHERE Id IN :orderIds WITH SECURITY_ENFORCED];
        
        // Process orders...
        for (Order o : orders) {
            o.Status = 'Processed';
        }
        update orders;
        
        // Chain next job if needed
        if (hasMoreWork()) {
            System.enqueueJob(new NextStepJob(processedIds));
        }
    }
}

// Enqueue the job
System.enqueueJob(new OrderProcessingJob(orderIds));
```

### Batch Apex

```apex
public with sharing class AccountCleanupBatch implements Database.Batchable<SObject>, Database.Stateful {
    
    private Integer recordsProcessed = 0;
    
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(
            'SELECT Id, LastActivityDate FROM Account WHERE LastActivityDate < LAST_N_DAYS:365'
        );
    }
    
    public void execute(Database.BatchableContext bc, List<Account> scope) {
        for (Account acc : scope) {
            acc.Status__c = 'Inactive';
        }
        update scope;
        recordsProcessed += scope.size();
    }
    
    public void finish(Database.BatchableContext bc) {
        System.debug('Batch complete. Records processed: ' + recordsProcessed);
    }
}

// Execute
Database.executeBatch(new AccountCleanupBatch(), 200); // 200 records per batch
```

### Schedulable Apex

```apex
public with sharing class WeeklyCleanupScheduler implements Schedulable {
    
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new AccountCleanupBatch(), 200);
    }
}

// Schedule via Apex
String cronExp = '0 0 2 ? * SAT'; // Every Saturday at 2 AM
System.schedule('Weekly Account Cleanup', cronExp, new WeeklyCleanupScheduler());
```

## Exception Handling

```apex
public with sharing class OrderService {
    
    public void processOrder(Id orderId) {
        Savepoint sp = Database.setSavepoint();
        
        try {
            Order ord = [SELECT Id, Status FROM Order WHERE Id = :orderId WITH SECURITY_ENFORCED];
            
            if (ord.Status == 'Cancelled') {
                throw new OrderException('Cannot process a cancelled order.');
            }
            
            // Process order...
            ord.Status = 'Processed';
            update ord;
            
        } catch (QueryException e) {
            System.debug(LoggingLevel.ERROR, 'Query error: ' + e.getMessage());
            Database.rollback(sp);
            throw new OrderException('Failed to retrieve order: ' + e.getMessage(), e);
            
        } catch (DmlException e) {
            System.debug(LoggingLevel.ERROR, 'DML error: ' + e.getMessage());
            Database.rollback(sp);
            throw new OrderException('Failed to update order: ' + e.getMessage(), e);
            
        } catch (OrderException e) {
            Database.rollback(sp);
            throw e; // Re-throw custom exceptions
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Unexpected error: ' + e.getMessage() + '\n' + e.getStackTraceString());
            Database.rollback(sp);
            throw new OrderException('An unexpected error occurred.', e);
        }
    }
    
    // Custom exception class
    public class OrderException extends Exception {}
}
```

## Annotations

| Annotation | Purpose |
|---|---|
| `@AuraEnabled` | Expose method to LWC/Aura components |
| `@AuraEnabled(cacheable=true)` | Wire-compatible, cacheable method (read-only) |
| `@future` | Async execution |
| `@future(callout=true)` | Async execution with callout support |
| `@InvocableMethod` | Callable from Flows, Process Builder, REST API |
| `@InvocableVariable` | Input/output variable for invocable methods |
| `@isTest` | Test class or method |
| `@TestSetup` | Setup method for test data |
| `@TestVisible` | Make private members visible in tests |
| `@ReadOnly` | Read-only mode (increased query limits) |
| `@RemoteAction` | Visualforce JavaScript Remoting |
| `@RestResource` | Custom REST endpoint |
| `@HttpGet/@HttpPost/@HttpPut/@HttpPatch/@HttpDelete` | REST methods |
| `@SuppressWarnings` | Suppress specific compiler warnings |
| `@JsonAccess` | Control JSON serialization/deserialization visibility |

## Enums

```apex
// Custom enum
public enum Season {
    SPRING, SUMMER, FALL, WINTER
}

// Usage
Season current = Season.SUMMER;
if (current == Season.SUMMER) {
    System.debug('Beach time!');
}

// System enums
System.TriggerOperation op = Trigger.operationType;
LoggingLevel level = LoggingLevel.ERROR;
DisplayType dt = Schema.DisplayType.PICKLIST;
```

## Working with SObjects Dynamically

### Dynamic Field Access

```apex
// Get/put fields dynamically
SObject record = new Account();
record.put('Name', 'Dynamic Account');
record.put('Industry', 'Technology');
String name = (String) record.get('Name');

// Describe calls for metadata inspection
Schema.DescribeSObjectResult accountDescribe = Account.SObjectType.getDescribe();
Map<String, Schema.SObjectField> fieldMap = accountDescribe.fields.getMap();

for (String fieldName : fieldMap.keySet()) {
    Schema.DescribeFieldResult fieldDescribe = fieldMap.get(fieldName).getDescribe();
    System.debug(fieldName + ' | Type: ' + fieldDescribe.getType() + 
                 ' | Label: ' + fieldDescribe.getLabel() +
                 ' | Accessible: ' + fieldDescribe.isAccessible());
}
```

### Dynamic SOQL

```apex
// Secure dynamic SOQL with Database.queryWithBinds (API v57.0+)
String queryStr = 'SELECT Id, Name FROM Account WHERE Industry = :ind LIMIT :lim';
Map<String, Object> binds = new Map<String, Object>{
    'ind' => 'Technology',
    'lim' => 100
};
List<Account> results = Database.queryWithBinds(queryStr, binds, AccessLevel.USER_MODE);
```

---

## Further Reading

- [Apex Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/)
- [Apex Reference](https://developer.salesforce.com/docs/atlas.en-us.apexref.meta/apexref/)
- [Trailhead: Apex Basics](https://trailhead.salesforce.com/content/learn/modules/apex_database)
