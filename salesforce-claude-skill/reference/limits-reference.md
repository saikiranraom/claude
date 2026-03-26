# Governor Limits Reference

Quick reference for Salesforce governor limits. Values represent **per-transaction** limits unless noted otherwise.

---

## Apex Execution Limits

| Limit | Synchronous | Asynchronous |
|---|---|---|
| **SOQL queries** | 100 | 200 |
| **Records retrieved by SOQL** | 50,000 | 50,000 |
| **SOSL searches** | 20 | 20 |
| **Records retrieved by SOSL** | 2,000 | 2,000 |
| **DML statements** | 150 | 150 |
| **Records processed by DML** | 10,000 | 10,000 |
| **Callouts (HTTP/SOAP)** | 100 | 100 |
| **Total callout time** | 120 sec | 120 sec |
| **Single callout timeout** | 120 sec | 120 sec |
| **Callout request size** | 12 MB | 12 MB |
| **Callout response size** | 12 MB | 12 MB |
| **Heap size** | 6 MB | 12 MB |
| **CPU time** | 10,000 ms | 60,000 ms |
| **Queueable jobs added** | 50 | 1 |
| **@future calls** | 50 | 0 (not allowed) |
| **Batch Apex jobs (executeBatch)** | 5 | 5 |
| **sendEmail calls** | 10 | 10 |
| **Email invocations** | 10 | 10 |
| **EventBus.publish** | 150 | 150 |
| **Push notifications** | 10 | 10 |

## SOQL-Specific Limits

| Limit | Value |
|---|---|
| SOQL query length | 100,000 characters |
| Child relationships in query | 20 |
| Records returned (queryMore) | 2,000 per batch |
| Aggregate queries per transaction | 100 (sync), 200 (async) |
| GROUP BY fields | 4 (max per query) |
| Subquery rows per parent | 200 |
| Long text fields in SOQL | Not directly queryable in WHERE |

## DML and Data Limits

| Limit | Value |
|---|---|
| Records per DML statement | 10,000 |
| Trigger batch size | 200 records max |
| Cascade delete limit | 50,000 records |
| Upsert by external ID | 10,000 records |
| Maximum result set (query) | 50,000 rows per transaction |

## API Limits (24-Hour Rolling Window)

| Edition | Base API Calls | Per User-License |
|---|---|---|
| Developer Edition | 15,000 | — |
| Enterprise Edition | 100,000 | +1,000/user |
| Unlimited Edition | 100,000 | +5,000/user |
| Performance Edition | 100,000 | +5,000/user |

### Concurrent API Limits

| Limit | Value |
|---|---|
| Concurrent API requests (long-running >20s) | 25 |
| Concurrent Streaming API clients | 2,000 (varies by edition) |

## Bulk API Limits

| Limit | Value |
|---|---|
| Batch size | 10,000 records (Bulk API 2.0) |
| Batches per job | 250 |
| File upload size per batch | 150 MB (Bulk API 2.0) |
| Jobs per 24 hours | 15,000 (query) |
| Concurrent Bulk API jobs | 5,000 |

## Storage Limits

| Storage Type | Allocation |
|---|---|
| **Data storage** | Varies by edition (e.g., Enterprise: 10 GB + 20 MB/user) |
| **File storage** | Varies by edition (e.g., Enterprise: 10 GB + 2 GB/user) |
| **Big Object storage** | 1 million records per org (standard) |
| **Platform Event delivery** | 250,000 events/hour (standard) |

## Async Limits

| Type | Limit |
|---|---|
| **@future calls per 24h** | 250,000 or (200 × number of licenses), whichever is greater |
| **Batch Apex jobs queued/active** | 100 in the queue (5 active simultaneously) |
| **Batch Apex execute invocations per 24h** | 250,000 |
| **Queueable jobs per 24h** | 250,000 |
| **Scheduled Apex jobs** | 100 |
| **Queueable chain depth** | 1 in synchronous, unlimited in @future/queueable context (effectively 1 per execute) |

## Flow Limits

| Limit | Value |
|---|---|
| Executed elements per flow interview | 2,000 |
| Executed elements per transaction (all flows) | 2,000 |
| Record-Triggered Flows per object per operation | No hard limit, but best practice: 1 |
| Screen Flow screens visited | 200 |
| Schedule-Triggered Flow records per batch | 250,000 |

## Email Limits

| Limit | Value |
|---|---|
| Single emails per day | 5,000 (org-wide) |
| Mass emails per day | Based on edition (e.g., Enterprise: 1,000) |
| Email attachments size | 3 MB per message |

## Checking Limits in Apex

```apex
// Check specific limits
System.debug('SOQL queries: ' + Limits.getQueries() + ' / ' + Limits.getLimitQueries());
System.debug('DML statements: ' + Limits.getDmlStatements() + ' / ' + Limits.getLimitDmlStatements());
System.debug('DML rows: ' + Limits.getDmlRows() + ' / ' + Limits.getLimitDmlRows());
System.debug('Heap size: ' + Limits.getHeapSize() + ' / ' + Limits.getLimitHeapSize());
System.debug('CPU time: ' + Limits.getCpuTime() + ' / ' + Limits.getLimitCpuTime());
System.debug('Callouts: ' + Limits.getCallouts() + ' / ' + Limits.getLimitCallouts());
System.debug('Future calls: ' + Limits.getFutureCalls() + ' / ' + Limits.getLimitFutureCalls());
System.debug('Queueable jobs: ' + Limits.getQueueableJobs() + ' / ' + Limits.getLimitQueueableJobs());
```

## Monitoring Org Limits

```apex
Map<String, System.OrgLimit> limitsMap = OrgLimits.getMap();

System.OrgLimit apiLimit = limitsMap.get('DailyApiRequests');
System.debug('API calls: ' + apiLimit.getValue() + ' / ' + apiLimit.getLimit());

System.OrgLimit storageLimit = limitsMap.get('DataStorageMB');
System.debug('Data Storage (MB): ' + storageLimit.getValue() + ' / ' + storageLimit.getLimit());
```

```bash
# Via REST API
GET /services/data/v60.0/limits
```

---

## Further Reading

- [Execution Governors and Limits](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_gov_limits.htm)
- [API Request Limits](https://developer.salesforce.com/docs/atlas.en-us.salesforce_app_limits_cheatsheet.meta/salesforce_app_limits_cheatsheet/)
- [Allocations and Limits (Salesforce Help)](https://help.salesforce.com/s/articleView?id=sf.overview_limits_general.htm)
