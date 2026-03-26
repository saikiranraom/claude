# SOQL & SOSL Fundamentals

## Table of Contents
- [SOQL Overview](#soql-overview)
- [Basic Query Syntax](#basic-query-syntax)
- [WHERE Clause and Operators](#where-clause-and-operators)
- [Relationship Queries](#relationship-queries)
- [Aggregate Queries](#aggregate-queries)
- [Date Functions and Literals](#date-functions-and-literals)
- [Advanced SOQL Features](#advanced-soql-features)
- [SOSL Overview](#sosl-overview)
- [Performance Optimization](#performance-optimization)
- [Common Patterns](#common-patterns)
- [Anti-Patterns](#anti-patterns)

---

## SOQL Overview

**SOQL (Salesforce Object Query Language)** is a query language for reading data from Salesforce objects. It resembles SQL but with key differences:
- No `JOIN` keyword — use relationship queries instead
- No `SELECT *` — must specify fields explicitly
- No table aliases
- Limited to one primary object per query (plus related objects)
- Returns SObject instances directly in Apex

## Basic Query Syntax

```soql
SELECT field1, field2, field3
FROM ObjectName
WHERE condition
ORDER BY field1 ASC|DESC NULLS FIRST|LAST
LIMIT count
OFFSET count
```

### Examples

```soql
-- Basic query
SELECT Id, Name, Industry FROM Account

-- With WHERE clause
SELECT Id, Name FROM Account WHERE Industry = 'Technology'

-- Multiple conditions
SELECT Id, Name, Amount
FROM Opportunity
WHERE StageName = 'Closed Won'
  AND Amount > 100000
  AND CloseDate = THIS_YEAR

-- ORDER BY
SELECT Id, Name, CreatedDate
FROM Account
ORDER BY CreatedDate DESC
LIMIT 100

-- OFFSET for pagination
SELECT Id, Name FROM Account ORDER BY Name LIMIT 20 OFFSET 40

-- TYPEOF (polymorphic fields)
SELECT Id, Subject,
    TYPEOF What
        WHEN Account THEN Name, Industry
        WHEN Opportunity THEN Name, Amount
    END
FROM Task
```

## WHERE Clause and Operators

### Comparison Operators

| Operator | Description | Example |
|---|---|---|
| `=` | Equals | `Industry = 'Technology'` |
| `!=` | Not equals | `Status != 'Closed'` |
| `<`, `>` | Less/greater than | `Amount > 100000` |
| `<=`, `>=` | Less/greater or equal | `CloseDate >= 2024-01-01` |
| `IN` | In a set of values | `Industry IN ('Tech', 'Finance')` |
| `NOT IN` | Not in a set | `Status NOT IN ('Closed', 'Cancelled')` |
| `LIKE` | Pattern matching | `Name LIKE 'Acme%'` |
| `INCLUDES` | Multi-select picklist contains | `Interests__c INCLUDES ('Golf')` |
| `EXCLUDES` | Multi-select picklist excludes | `Interests__c EXCLUDES ('Golf')` |

### LIKE Patterns

```soql
-- Starts with
SELECT Id, Name FROM Account WHERE Name LIKE 'Acme%'

-- Ends with (avoid — can't use index)
SELECT Id, Name FROM Account WHERE Name LIKE '%Corp'

-- Contains (avoid — can't use index)
SELECT Id, Name FROM Account WHERE Name LIKE '%Corp%'

-- Single character wildcard
SELECT Id, Name FROM Account WHERE Name LIKE 'A_me'
```

> **Warning:** Leading wildcards (`LIKE '%term'`) cannot use database indexes and cause full table scans. On large objects (>100K records), this can be extremely slow. Use SOSL for full-text search instead.

### Logical Operators

```soql
-- AND
SELECT Id FROM Account WHERE Industry = 'Technology' AND AnnualRevenue > 1000000

-- OR
SELECT Id FROM Account WHERE Industry = 'Technology' OR Industry = 'Finance'

-- NOT
SELECT Id FROM Account WHERE NOT Industry = 'Technology'

-- Parentheses for complex logic
SELECT Id FROM Account
WHERE (Industry = 'Technology' OR Industry = 'Finance')
  AND AnnualRevenue > 1000000
  AND CreatedDate = THIS_YEAR
```

### NULL Handling

```soql
-- Check for null
SELECT Id, Name FROM Contact WHERE AccountId = null
SELECT Id, Name FROM Contact WHERE AccountId != null

-- In Apex: bind variable can be null
String industry = null;
List<Account> accs = [SELECT Id FROM Account WHERE Industry = :industry]; // Returns records where Industry IS null
```

## Relationship Queries

### Parent-to-Child (Subquery)

Query child records within the parent query:

```soql
-- Get accounts with their contacts
SELECT Id, Name,
    (SELECT Id, FirstName, LastName, Email FROM Contacts)
FROM Account
WHERE Industry = 'Technology'

-- Get accounts with their opportunities
SELECT Id, Name,
    (SELECT Id, Name, Amount, StageName FROM Opportunities WHERE StageName = 'Closed Won')
FROM Account

-- Custom object relationship (use __r suffix)
SELECT Id, Name,
    (SELECT Id, Line_Amount__c FROM Order_Lines__r)
FROM Customer_Order__c
```

> **Note:** Child subqueries use the **relationship name**, not the object API name. For standard relationships, this is the plural (e.g., `Contacts`, `Opportunities`). For custom relationships, it's `Relationship_Name__r`.

### Child-to-Parent (Dot Notation)

Access parent fields from a child query:

```soql
-- Contact → Account (standard relationship)
SELECT Id, FirstName, LastName, Account.Name, Account.Industry
FROM Contact
WHERE Account.Industry = 'Technology'

-- Custom relationship
SELECT Id, Line_Amount__c, Customer_Order__r.Order_Total__c, Customer_Order__r.Status__c
FROM Order_Line__c
WHERE Customer_Order__r.Status__c = 'Active'

-- Multiple levels (up to 5 for standard, 5 for custom)
SELECT Id, Contact.Account.Owner.Name FROM Case
```

### Relationship Limits

| Relationship Type | Max Levels (Parent) | Max Child Subqueries |
|---|---|---|
| Standard | 5 levels | 20 per query |
| Custom | 5 levels | 20 per query |

## Aggregate Queries

```soql
-- COUNT
SELECT COUNT() FROM Account WHERE Industry = 'Technology'
-- Returns integer (use Limits.getAggregateQueries())

SELECT COUNT(Id) cnt FROM Account GROUP BY Industry

-- SUM, AVG, MIN, MAX
SELECT Industry,
    COUNT(Id) cnt,
    SUM(AnnualRevenue) totalRevenue,
    AVG(AnnualRevenue) avgRevenue,
    MIN(AnnualRevenue) minRevenue,
    MAX(AnnualRevenue) maxRevenue
FROM Account
WHERE Industry != null
GROUP BY Industry
HAVING COUNT(Id) > 5
ORDER BY COUNT(Id) DESC

-- COUNT_DISTINCT
SELECT COUNT_DISTINCT(Industry) FROM Account
```

### Using Aggregate Results in Apex

```apex
List<AggregateResult> results = [
    SELECT Industry, COUNT(Id) cnt, SUM(AnnualRevenue) totalRev
    FROM Account
    WHERE Industry != null
    GROUP BY Industry
];

for (AggregateResult ar : results) {
    String industry = (String) ar.get('Industry');
    Integer count = (Integer) ar.get('cnt');
    Decimal totalRevenue = (Decimal) ar.get('totalRev');
    System.debug(industry + ': ' + count + ' accounts, $' + totalRevenue);
}
```

## Date Functions and Literals

### Date Literals

```soql
SELECT Id, Name FROM Opportunity WHERE CloseDate = TODAY
SELECT Id FROM Account WHERE CreatedDate = YESTERDAY
SELECT Id FROM Account WHERE CreatedDate = THIS_WEEK
SELECT Id FROM Account WHERE CreatedDate = THIS_MONTH
SELECT Id FROM Account WHERE CreatedDate = THIS_QUARTER
SELECT Id FROM Account WHERE CreatedDate = THIS_YEAR
SELECT Id FROM Account WHERE CreatedDate = THIS_FISCAL_QUARTER
SELECT Id FROM Account WHERE CreatedDate = THIS_FISCAL_YEAR
SELECT Id FROM Account WHERE CreatedDate = LAST_N_DAYS:30
SELECT Id FROM Account WHERE CreatedDate = NEXT_N_DAYS:7
SELECT Id FROM Account WHERE CreatedDate = LAST_N_MONTHS:6
SELECT Id FROM Account WHERE CreatedDate = LAST_N_YEARS:2
SELECT Id FROM Account WHERE CreatedDate > LAST_N_DAYS:90
```

### Date Functions (in GROUP BY and SELECT)

```soql
-- Group by calendar month
SELECT CALENDAR_MONTH(CloseDate) month, SUM(Amount) total
FROM Opportunity
WHERE StageName = 'Closed Won'
GROUP BY CALENDAR_MONTH(CloseDate)
ORDER BY CALENDAR_MONTH(CloseDate)

-- Group by year and month
SELECT CALENDAR_YEAR(CloseDate) yr, CALENDAR_MONTH(CloseDate) mo, COUNT(Id)
FROM Opportunity
GROUP BY CALENDAR_YEAR(CloseDate), CALENDAR_MONTH(CloseDate)

-- Other date functions: DAY_IN_MONTH, DAY_IN_WEEK, DAY_IN_YEAR,
-- DAY_ONLY, HOUR_IN_DAY, WEEK_IN_MONTH, WEEK_IN_YEAR,
-- FISCAL_MONTH, FISCAL_QUARTER, FISCAL_YEAR
```

## Advanced SOQL Features

### WITH SECURITY_ENFORCED

```soql
SELECT Id, Name, AnnualRevenue
FROM Account
WITH SECURITY_ENFORCED
-- Throws exception if user lacks field-level access to any queried field
```

### FOR UPDATE (Record Locking)

```soql
-- Lock records to prevent concurrent updates
SELECT Id, Status__c FROM Customer_Order__c WHERE Id = :orderId FOR UPDATE
-- Lock is held until the transaction completes
```

> **Warning:** `FOR UPDATE` can cause deadlocks if multiple transactions lock records in different orders. Always lock records in a consistent order (e.g., by Id).

### FOR REFERENCE and FOR VIEW

```soql
-- Track that these records were viewed (updates Recent Items)
SELECT Id, Name FROM Account WHERE Id = :accountId FOR VIEW

-- Track that these records were referenced
SELECT Id, Name FROM Account WHERE Id = :accountId FOR REFERENCE
```

### USING SCOPE

```soql
-- Filter by scope
SELECT Id, Name FROM Account USING SCOPE Mine
-- Scopes: Mine, Team, Everything (default), Delegated, MineAndMyGroups
```

### All Rows (Including Deleted)

```soql
-- Include soft-deleted records (Recycle Bin)
SELECT Id, Name FROM Account WHERE IsDeleted = true ALL ROWS
```

### Bind Variables in Apex

```apex
String searchTerm = userInput;
Date cutoff = Date.today().addDays(-30);
Set<Id> accountIds = new Set<Id>{'001...', '001...'};

List<Account> results = [
    SELECT Id, Name
    FROM Account
    WHERE Name LIKE :('%' + String.escapeSingleQuotes(searchTerm) + '%')
      AND CreatedDate >= :cutoff
      AND Id IN :accountIds
    WITH SECURITY_ENFORCED
    LIMIT 100
];
```

## SOSL Overview

**SOSL (Salesforce Object Search Language)** performs full-text searches across multiple objects simultaneously.

### Syntax

```soql
FIND {searchTerm} IN ALL FIELDS
RETURNING ObjectType1(Field1, Field2), ObjectType2(Field1, Field2)
```

### Examples

```soql
-- Search across Account and Contact
FIND {Acme} IN ALL FIELDS
RETURNING Account(Id, Name, Industry), Contact(Id, FirstName, LastName, Email)

-- Search in specific fields
FIND {john@example.com} IN EMAIL FIELDS
RETURNING Contact(Id, Name, Email), Lead(Id, Name, Email)

-- With WHERE clause
FIND {Cloud} IN NAME FIELDS
RETURNING Account(Id, Name WHERE Industry = 'Technology' LIMIT 10)

-- Search fields options: ALL FIELDS, NAME FIELDS, EMAIL FIELDS, PHONE FIELDS, SIDEBAR FIELDS
```

### SOSL in Apex

```apex
String searchTerm = 'Acme';
List<List<SObject>> searchResults = [
    FIND :searchTerm IN ALL FIELDS
    RETURNING Account(Id, Name, Industry LIMIT 20),
              Contact(Id, FirstName, LastName, AccountId LIMIT 20)
];

List<Account> accounts = (List<Account>) searchResults[0];
List<Contact> contacts = (List<Contact>) searchResults[1];
```

### SOQL vs. SOSL

| Aspect | SOQL | SOSL |
|---|---|---|
| **Purpose** | Precise record retrieval | Full-text search |
| **Objects** | One primary + related | Multiple objects simultaneously |
| **Matching** | Exact, LIKE patterns | Fuzzy, tokenized search |
| **Indexed** | Uses standard indexes | Uses search index (updated with slight delay) |
| **Best for** | Known criteria queries | User search boxes, global search |
| **Limit** | 100 per transaction (sync) | 20 per transaction |
| **Results** | Up to 50,000 rows | Up to 2,000 rows |

## Performance Optimization

### Selective Queries

A query is **selective** when it can use an index to return less than a threshold of total records:

- Standard index threshold: < 30% of first million records + 15% of remaining
- For large objects (>1M records), non-selective queries fail with `Non-selective query` error

```soql
-- ✅ Selective: Uses indexed field (Id, Name, ExternalId, Lookup)
SELECT Id FROM Account WHERE Id = '001000000000001'
SELECT Id FROM Account WHERE External_Id__c = 'EXT-12345'
SELECT Id FROM Contact WHERE AccountId = '001000000000001'

-- ❌ Non-selective: Full table scan
SELECT Id FROM Account WHERE Description LIKE '%text%'
SELECT Id FROM Account WHERE Custom_Unindexed_Field__c = 'value'
```

### Indexable Fields (Automatic)

Salesforce automatically indexes:
- `Id`, `Name`, `OwnerId`, `CreatedDate`, `SystemModstamp`
- Lookup/Master-Detail relationship fields
- `ExternalId` fields
- `RecordTypeId`
- Unique fields

### Query Optimization Tips

1. **Filter on indexed fields** in WHERE clause
2. **Avoid leading wildcards**: `LIKE '%term'`
3. **Avoid negative operators** on non-indexed fields: `!=`, `NOT IN`, `NOT LIKE`
4. **Use LIMIT** when you don't need all results
5. **Use bind variables** instead of string concatenation
6. **Select only needed fields** to reduce heap usage
7. **Use relationship queries** instead of separate queries

## Common Patterns

### Retrieve Records by ID Set

```apex
Set<Id> accountIds = new Set<Id>();
for (Contact c : contacts) {
    if (c.AccountId != null) accountIds.add(c.AccountId);
}
Map<Id, Account> accountMap = new Map<Id, Account>(
    [SELECT Id, Name, Industry FROM Account WHERE Id IN :accountIds WITH SECURITY_ENFORCED]
);
```

### Paginated Query

```apex
public class AccountPagination {
    private static final Integer PAGE_SIZE = 20;
    
    @AuraEnabled(cacheable=true)
    public static List<Account> getPage(Integer pageNumber) {
        Integer offset = (pageNumber - 1) * PAGE_SIZE;
        return [
            SELECT Id, Name, Industry
            FROM Account
            ORDER BY Name
            LIMIT :PAGE_SIZE
            OFFSET :offset
        ];
    }
}
```

> **Warning:** `OFFSET` has a maximum of 2,000. For deeper pagination, use a cursor-based approach with a `WHERE Id > :lastId` pattern.

### Dynamic SOQL (Secure)

```apex
public with sharing class DynamicQueryBuilder {
    
    public static List<SObject> search(String objectName, String searchField, String searchValue) {
        // Validate object and field names against Schema
        Schema.SObjectType sot = Schema.getGlobalDescribe().get(objectName);
        if (sot == null) throw new QueryException('Invalid object: ' + objectName);
        
        Map<String, Schema.SObjectField> fields = sot.getDescribe().fields.getMap();
        if (!fields.containsKey(searchField.toLowerCase())) {
            throw new QueryException('Invalid field: ' + searchField);
        }
        
        // Build query with bind variable (safe from injection)
        String query = 'SELECT Id, Name FROM ' + String.escapeSingleQuotes(objectName)
                     + ' WHERE ' + String.escapeSingleQuotes(searchField) + ' = :searchValue'
                     + ' WITH SECURITY_ENFORCED LIMIT 100';
        
        return Database.queryWithBinds(
            query,
            new Map<String, Object>{ 'searchValue' => searchValue },
            AccessLevel.USER_MODE
        );
    }
}
```

## Anti-Patterns

| Anti-Pattern | Problem | Better Approach |
|---|---|---|
| `SELECT Id, Name FROM Account` (no WHERE) | Returns ALL accounts, hits row limits | Add WHERE clause + LIMIT |
| `SELECT * FROM Account` | Not valid SOQL | Explicitly list needed fields |
| SOQL inside a loop | 100 SOQL query limit | Query once, use Map |
| `LIKE '%search%'` on large objects | Full table scan, slow | Use SOSL for full-text search |
| String concatenation in queries | SOQL injection risk | Use bind variables (`:variableName`) |
| Not using `WITH SECURITY_ENFORCED` | FLS bypass | Always enforce FLS |
| Querying unused fields | Wastes heap space | Only SELECT fields you use |
| Deep subqueries (>20) | Query compilation failure | Split into separate queries |

---

## Further Reading

- [SOQL and SOSL Reference](https://developer.salesforce.com/docs/atlas.en-us.soql_sosl.meta/soql_sosl/)
- [SOQL Query Optimization](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/langCon_apex_SOQL_VLSQ.htm)
- [Trailhead: SOQL for Admins](https://trailhead.salesforce.com/content/learn/modules/soql-for-admins)
