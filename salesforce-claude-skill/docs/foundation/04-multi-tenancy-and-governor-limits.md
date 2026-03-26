# 04 — Multi-Tenancy and Governor Limits

## Table of Contents
- [Why Governor Limits Exist](#why-governor-limits-exist)
- [Per-Transaction Apex Limits](#per-transaction-apex-limits)
- [SOQL and SOSL Limits](#soql-and-sosl-limits)
- [DML Limits](#dml-limits)
- [Callout Limits](#callout-limits)
- [Heap and CPU Limits](#heap-and-cpu-limits)
- [Asynchronous Limits](#asynchronous-limits)
- [API Limits](#api-limits)
- [Data and Storage Limits](#data-and-storage-limits)
- [LWC-Specific Limits](#lwc-specific-limits)
- [How to Monitor Limits](#how-to-monitor-limits)
- [Strategies for Staying Within Limits](#strategies-for-staying-within-limits)
- [Common Limit Violations and Fixes](#common-limit-violations-and-fixes)

---

## Why Governor Limits Exist

Salesforce is a **multi-tenant platform** — thousands of organizations share the same compute, memory, and database resources. Governor limits are the platform's mechanism for ensuring **fair resource distribution**.

Think of governor limits as speed limits on a shared highway:
- Without them, one tenant's runaway process could degrade performance for everyone
- They force you to write efficient, bulkified code
- They are **non-negotiable** — you cannot raise them by contacting Salesforce support (with rare exceptions like API call increases via add-on licenses)

> **Key Insight:** Governor limits are evaluated **per transaction**, not per user or per org. A transaction is a single execution context — a trigger invocation, an API call, a Visualforce page load, an LWC wire adapter call, etc.

## Per-Transaction Apex Limits

### Synchronous Context

| Limit | Value | Notes |
|---|---|---|
| Total SOQL queries | **100** | Includes queries in triggers, classes, and called methods |
| Total records retrieved by SOQL | **50,000** | Across all queries in the transaction |
| Total SOSL queries | **20** | Full-text search operations |
| Total records retrieved by SOSL | **2,000** | Across all SOSL queries |
| Total DML statements | **150** | insert, update, delete, upsert, undelete, merge |
| Total records processed by DML | **10,000** | Across all DML statements |
| Total callouts (HTTP/Web Service) | **100** | Includes REST, SOAP, and HTTP callouts |
| Maximum callout timeout | **120 seconds** (individual), **120 seconds** (total) | Per single callout |
| Total heap size | **6 MB** | Memory used by variables, collections, etc. |
| Maximum CPU time | **10,000 ms** (10 seconds) | Wall clock time on Salesforce servers |
| Maximum execution time | **10 minutes** | After which the transaction is killed |
| Total email invocations | **10** | `Messaging.sendEmail()` calls |
| Total `@future` calls | **50** | Per transaction |
| Total queueable jobs added | **50** | Per transaction |
| Total `EventBus.publish()` calls | **150** | Platform events published |
| Maximum regex compilation | **1,000,000** | Cumulative characters in regex patterns |

### Asynchronous Context (Batch, Queueable, Future, Scheduled)

| Limit | Value | Change from Sync |
|---|---|---|
| Total SOQL queries | **200** | 2× synchronous |
| Total heap size | **12 MB** | 2× synchronous |
| Maximum CPU time | **60,000 ms** (60 seconds) | 6× synchronous |
| Total callout timeout | **120 seconds** | Same |
| Other limits | Same as synchronous | — |

## SOQL and SOSL Limits

### SOQL Query Limits

```apex
// BAD: Query inside a loop — will hit 100 SOQL limit with just 100 records
for (Contact c : contacts) {
    Account a = [SELECT Id, Name FROM Account WHERE Id = :c.AccountId]; // SOQL in loop!
}

// GOOD: Query once, use a Map
Set<Id> accountIds = new Set<Id>();
for (Contact c : contacts) {
    if (c.AccountId != null) accountIds.add(c.AccountId);
}
Map<Id, Account> accountMap = new Map<Id, Account>(
    [SELECT Id, Name FROM Account WHERE Id IN :accountIds WITH SECURITY_ENFORCED]
);
for (Contact c : contacts) {
    Account a = accountMap.get(c.AccountId);
    // Process...
}
```

### SOQL Performance Considerations

| Practice | Impact |
|---|---|
| Use indexed fields in WHERE clauses | Query optimizer uses indexes → fast |
| Avoid `LIKE '%term'` (leading wildcard) | Cannot use index → full table scan |
| Avoid `!= null` and `NOT IN` | Poor selectivity on large tables |
| Use `LIMIT` when you don't need all results | Reduces records retrieved |
| Use selective queries on large objects | Must return <10% of total records for index use |
| Avoid `SELECT` with unused fields | Increases heap usage unnecessarily |

### Query Plan Tool

In Developer Console → Query Editor → Check "Use Tooling API" → Run:
```soql
SELECT Id, Name FROM Account WHERE Industry = 'Technology'
```
Click **Query Plan** to see if the optimizer uses an index or performs a full scan.

## DML Limits

### DML Statement Limit: 150

```apex
// BAD: DML inside a loop
for (Account a : accountsToUpdate) {
    a.Status__c = 'Processed';
    update a;  // DML in loop! Hits 150 limit with 150 records
}

// GOOD: Collect and DML once
for (Account a : accountsToUpdate) {
    a.Status__c = 'Processed';
}
update accountsToUpdate;  // Single DML for all records
```

### DML Row Limit: 10,000

```apex
// If you need to insert more than 10,000 records, use Batch Apex
// Each batch execute() gets its own governor limits for up to 200 records
```

### Partial DML for Error Handling

```apex
// Database.insert allows partial success
Database.SaveResult[] results = Database.insert(records, false); // false = allow partial
for (Integer i = 0; i < results.size(); i++) {
    if (!results[i].isSuccess()) {
        for (Database.Error err : results[i].getErrors()) {
            System.debug('Error on record ' + i + ': ' + err.getMessage());
        }
    }
}
```

## Callout Limits

| Limit | Value |
|---|---|
| Max callouts per transaction | 100 |
| Max timeout per callout | 120,000 ms (120 seconds) |
| Max cumulative timeout | 120,000 ms |
| Max request size | 12 MB (synchronous) |
| Max response size | 12 MB (synchronous) |
| Callouts not allowed in | Triggers (synchronous), before-save Flows |

### Callout Best Practices

```apex
// Always use Named Credentials for authentication
HttpRequest req = new HttpRequest();
req.setEndpoint('callout:My_Named_Credential/api/v1/orders');
req.setMethod('GET');
req.setTimeout(30000); // 30-second timeout (be explicit)
req.setHeader('Content-Type', 'application/json');

Http http = new Http();
HttpResponse res = http.send(req);

if (res.getStatusCode() == 200) {
    // Process response
} else {
    // Handle error — log, retry logic, or throw exception
    System.debug(LoggingLevel.ERROR,
        'Callout failed: ' + res.getStatusCode() + ' ' + res.getBody());
}
```

> **Warning:** You cannot make callouts in the same transaction that has open DML operations (uncommitted work). Use `@future(callout=true)` or Queueable to separate the callout from the trigger transaction.

## Heap and CPU Limits

### Heap Size: 6 MB (Sync) / 12 MB (Async)

The heap is the total memory used by all variables in the transaction:

```apex
// Monitor heap usage in critical code paths
Integer heapBefore = Limits.getHeapSize();
// ... your processing ...
Integer heapAfter = Limits.getHeapSize();
System.debug('Heap used: ' + (heapAfter - heapBefore) + ' bytes');
System.debug('Heap remaining: ' + (Limits.getLimitHeapSize() - heapAfter) + ' bytes');
```

**Heap reduction strategies:**
- Use SOQL `FOR` loops instead of loading all records into a Collection:
  ```apex
  // GOOD: Processes records in chunks of 200, reducing heap
  for (List<Account> chunk : [SELECT Id, Name FROM Account]) {
      // Each chunk is ~200 records
      processAccounts(chunk);
  }
  ```
- Set variables to `null` after use if they hold large data
- Avoid storing entire HTTP response bodies if you only need parts
- Use `Blob` carefully — large file processing can exhaust heap quickly

### CPU Time: 10,000 ms (Sync) / 60,000 ms (Async)

CPU time is the actual processing time on Salesforce servers (excludes callout wait time, DML wait time, and SOQL execution time):

```apex
// Monitor CPU time
System.debug('CPU time used: ' + Limits.getCpuTime() + ' ms');
System.debug('CPU time limit: ' + Limits.getLimitCpuTime() + ' ms');
```

**CPU reduction strategies:**
- Use Maps for lookups instead of nested loops (O(1) vs O(n²))
- Move complex processing to Batch Apex (60s CPU per execute)
- Use formula fields instead of Apex for calculated values
- Pre-filter data with selective SOQL instead of post-filtering in Apex

## Asynchronous Limits

### @future Methods

| Limit | Value |
|---|---|
| Max invocations per transaction | 50 |
| Max invocations per 24 hours (org) | 250,000 or (number of licenses × 200), whichever is greater |
| Parameters | Only primitive types and collections of primitives |
| Chaining | Cannot call @future from @future |

### Queueable Apex

| Limit | Value |
|---|---|
| Max enqueued per transaction | 50 |
| Chain depth | 1 in synchronous, unlimited in async |
| Parameters | Can pass complex objects (SObjects, custom classes) |

```apex
public class OrderProcessor implements Queueable, Database.AllowsCallouts {
    private List<Id> orderIds;
    
    public OrderProcessor(List<Id> orderIds) {
        this.orderIds = orderIds;
    }
    
    public void execute(QueueableContext context) {
        // Process orders...
        List<Order> orders = [SELECT Id, Status FROM Order 
                              WHERE Id IN :orderIds WITH SECURITY_ENFORCED];
        
        // Chain next step if needed
        if (!remainingWorkIds.isEmpty()) {
            System.enqueueJob(new OrderNotifier(remainingWorkIds));
        }
    }
}
```

### Batch Apex

| Limit | Value |
|---|---|
| Max concurrent batches per org | 5 (queries) + 100 (queued) |
| Scope size (records per execute) | 1–2,000 (default 200) |
| Max start method query result | 50 million records |
| Governor limits per execute | Fresh limits per execute() call |

### Scheduled Apex

| Limit | Value |
|---|---|
| Max scheduled jobs per org | 100 |
| Minimum interval | Every hour (using CRON expression) |
| Execution | Runs in its own async context |

## API Limits

### REST/SOAP API Call Limits (per 24-hour rolling window)

| Edition | Base Calls | Per-License Add |
|---|---|---|
| Enterprise | 1,000 per org | + 1,000 per full license |
| Unlimited | 5,000 per org | + 5,000 per full license |
| Performance | 5,000 per org | + 5,000 per full license |

Maximum cap: **1,000,000 API calls per 24 hours** (can be increased with API add-on licenses).

### Bulk API Limits

| Limit | Value |
|---|---|
| Batches per 24 hours (rolling) | 15,000 |
| Records per batch | 10,000 |
| Batch size (CSV) | 10 MB |
| Fields per record | 5,000 |
| Characters per record | 400,000 |

### Composite API

| Limit | Value |
|---|---|
| Subrequests per composite call | 25 |
| Subrequests per SObject Tree | 200 |
| Subrequests per SObject Collections | 200 |

## Data and Storage Limits

### Data Storage (per record)

| Record Type | Storage per Record |
|---|---|
| Standard objects (Account, Contact, etc.) | ~2 KB |
| Custom objects | ~2 KB |
| Big Objects | Varies |

### File Storage

| Edition | Base Storage | Per-License Add |
|---|---|---|
| Enterprise | 10 GB | + 2 GB per license |
| Unlimited | 10 GB | + 2 GB per license |

### Object and Field Limits

| Limit | Enterprise | Unlimited |
|---|---|---|
| Custom objects | 200 | 2,000 |
| Custom fields per object | 500 | 800 |
| Custom relationships per object | 40 | 40 |
| Validation rules per object | 500 | 500 |
| Total custom indexes (per object) | 20 | 20 |

## LWC-Specific Limits

| Limit | Value |
|---|---|
| Wire adapter calls per component | No hard limit, but each `@wire` call is a server round-trip |
| Maximum imperative Apex calls | Subject to transaction limits |
| Component nesting depth | Practical limit ~10 levels |
| Maximum page payload | 5 MB |
| `getRecord` fields parameter | 200 fields max |

## How to Monitor Limits

### In Apex Code

```apex
System.debug('SOQL queries used: ' + Limits.getQueries() + ' / ' + Limits.getLimitQueries());
System.debug('DML statements used: ' + Limits.getDmlStatements() + ' / ' + Limits.getLimitDmlStatements());
System.debug('DML rows used: ' + Limits.getDmlRows() + ' / ' + Limits.getLimitDmlRows());
System.debug('Heap size used: ' + Limits.getHeapSize() + ' / ' + Limits.getLimitHeapSize());
System.debug('CPU time used: ' + Limits.getCpuTime() + ' / ' + Limits.getLimitCpuTime());
System.debug('Callouts used: ' + Limits.getCallouts() + ' / ' + Limits.getLimitCallouts());
System.debug('Future calls used: ' + Limits.getFutureCalls() + ' / ' + Limits.getLimitFutureCalls());
System.debug('Queueable jobs used: ' + Limits.getQueueableJobs() + ' / ' + Limits.getLimitQueueableJobs());
```

### In Setup

- **System Overview**: Setup → System Overview (storage, API usage)
- **API Usage Notifications**: Setup → API Usage Notifications (alert at threshold)
- **Login History**: Setup → Login History
- **Debug Logs**: Setup → Debug Logs (per user, time-limited)

### In Developer Console

- **Query Plan** tool for SOQL optimization
- **Log Inspector** for governor limit consumption across a transaction
- **Limits tab** in Execution Overview

> **Best Practice:** Add governor limit monitoring to your logging framework for production troubleshooting. Log limit usage at the end of critical transactions.

## Strategies for Staying Within Limits

### 1. Bulkify Everything

```apex
// Pattern: Collect → Query → Map → Process → DML
public static void processContacts(List<Contact> contacts) {
    // Step 1: Collect parent IDs
    Set<Id> accountIds = new Set<Id>();
    for (Contact c : contacts) {
        if (c.AccountId != null) accountIds.add(c.AccountId);
    }
    
    // Step 2: Query once
    Map<Id, Account> accountMap = new Map<Id, Account>(
        [SELECT Id, Name, Industry FROM Account WHERE Id IN :accountIds WITH SECURITY_ENFORCED]
    );
    
    // Step 3: Process in memory
    List<Contact> toUpdate = new List<Contact>();
    for (Contact c : contacts) {
        Account a = accountMap.get(c.AccountId);
        if (a != null && a.Industry == 'Technology') {
            c.Description = 'Tech account contact';
            toUpdate.add(c);
        }
    }
    
    // Step 4: DML once
    if (!toUpdate.isEmpty()) {
        update toUpdate;
    }
}
```

### 2. Use Maps for O(1) Lookups

```apex
// O(n²) — nested loop scan
for (Contact c : contacts) {
    for (Account a : accounts) {
        if (c.AccountId == a.Id) { /* match */ }
    }
}

// O(n) — Map lookup
Map<Id, Account> accountMap = new Map<Id, Account>(accounts);
for (Contact c : contacts) {
    Account a = accountMap.get(c.AccountId); // O(1) lookup
}
```

### 3. Use Async for Heavy Processing

```apex
// Move heavy work out of the synchronous transaction
if (needsHeavyProcessing) {
    System.enqueueJob(new HeavyProcessingJob(recordIds));
}
```

### 4. Use Platform Cache

```apex
// Cache frequently-accessed data to reduce SOQL
Cache.OrgPartition orgPart = Cache.Org.getPartition('local.MyPartition');
List<Integration_Setting__mdt> settings = (List<Integration_Setting__mdt>) orgPart.get('integrationSettings');
if (settings == null) {
    settings = [SELECT DeveloperName, Endpoint__c FROM Integration_Setting__mdt];
    orgPart.put('integrationSettings', settings, 3600); // Cache for 1 hour
}
```

## Common Limit Violations and Fixes

| Error | Limit Violated | Fix |
|---|---|---|
| `System.LimitException: Too many SOQL queries: 101` | 100 SOQL per sync transaction | Move queries out of loops; use Maps |
| `System.LimitException: Too many DML statements: 151` | 150 DML per transaction | Collect records, single DML |
| `System.LimitException: Too many query rows: 50001` | 50,000 SOQL rows | Add LIMIT, filter more, use Batch Apex |
| `System.LimitException: Apex heap size too large` | 6 MB sync / 12 MB async | Use `for` loop queries, reduce collection sizes |
| `System.LimitException: Apex CPU time limit exceeded` | 10s sync / 60s async | Optimize algorithms, use async |
| `System.CalloutException: Read timed out` | Callout timeout | Increase timeout, use async, add retry |
| `System.LimitException: Too many callouts: 101` | 100 callouts per transaction | Batch callouts, use composite API |
| `System.LimitException: Too many future calls: 51` | 50 @future per transaction | Use Queueable instead of @future |

---

## Further Reading

- [Execution Governors and Limits](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_gov_limits.htm)
- [Salesforce API Limits Quick Reference](https://developer.salesforce.com/docs/atlas.en-us.salesforce_app_limits_cheatsheet.meta/salesforce_app_limits_cheatsheet/)
- [Understanding Execution Governors (Trailhead)](https://trailhead.salesforce.com/content/learn/modules/apex_database/apex_database_intro)
