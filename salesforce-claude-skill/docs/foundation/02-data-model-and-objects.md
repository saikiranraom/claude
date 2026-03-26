# 02 — Data Model and Objects

## Table of Contents
- [Overview](#overview)
- [Standard Objects](#standard-objects)
- [Custom Objects](#custom-objects)
- [Field Types](#field-types)
- [Relationships](#relationships)
- [Special Object Types](#special-object-types)
- [Schema Design Patterns](#schema-design-patterns)
- [Data Model Best Practices](#data-model-best-practices)
- [Common Pitfalls](#common-pitfalls)

---

## Overview

Salesforce uses a **metadata-driven relational data model** built on Oracle database infrastructure, but abstracted so developers interact with objects and fields rather than tables and columns. Every piece of data lives in an **object** (equivalent to a database table), and every object is composed of **fields** (equivalent to columns).

The platform provides ~800+ standard objects out of the box. You extend it by creating custom objects (`__c` suffix) with custom fields.

## Standard Objects

### Core CRM Objects

| Object | API Name | Purpose | Key Fields |
|---|---|---|---|
| Account | `Account` | Companies, organizations | Name, Industry, BillingAddress, OwnerId |
| Contact | `Contact` | People associated with accounts | FirstName, LastName, Email, AccountId |
| Opportunity | `Opportunity` | Sales deals | Name, StageName, CloseDate, Amount, AccountId |
| Lead | `Lead` | Unqualified prospects | FirstName, LastName, Company, Status, Email |
| Case | `Case` | Support tickets | Subject, Status, Priority, ContactId, AccountId |
| Campaign | `Campaign` | Marketing campaigns | Name, Type, Status, StartDate, EndDate |
| Task | `Task` | Activities (calls, emails, to-dos) | Subject, Status, WhoId, WhatId, ActivityDate |
| Event | `Event` | Calendar events | Subject, StartDateTime, EndDateTime, WhoId |

### Product & Pricing Objects

| Object | API Name | Purpose |
|---|---|---|
| Product2 | `Product2` | Product catalog items |
| Pricebook2 | `Pricebook2` | Price lists (one standard + custom) |
| PricebookEntry | `PricebookEntry` | Junction: Product + Pricebook + Price |
| OpportunityLineItem | `OpportunityLineItem` | Products on an opportunity |
| Order | `Order` | Purchase orders |
| OrderItem | `OrderItem` | Line items on an order |

### User & Security Objects

| Object | API Name | Purpose |
|---|---|---|
| User | `User` | System users |
| Profile | `Profile` | Base permissions (legacy — use permission sets) |
| PermissionSet | `PermissionSet` | Additive permissions |
| PermissionSetGroup | `PermissionSetGroup` | Groups of permission sets |
| Group | `Group` | Public groups and queues |
| UserRole | `UserRole` | Role hierarchy nodes |

### Health Cloud Objects (Industry-Specific)

| Object | API Name | Purpose |
|---|---|---|
| Care Program | `CareProgramEnrollee` | Patient enrollment in programs |
| Health Condition | `HealthCondition` | Patient conditions/diagnoses |
| Care Plan | `CarePlan` | Treatment plans |
| Clinical Encounter | `ClinicalEncounter` | Patient visits |
| Medication | `MedicationStatement` | Patient medications |

## Custom Objects

Custom objects extend the data model for your specific business needs.

### Naming Conventions

```
Object:  Customer_Order__c        (Custom object)
Field:   Order_Total__c           (Custom field)
Relationship: Account__c          (Lookup/Master-Detail custom field on custom object)
                                  (Generates Account__r as the relationship name)
```

### Custom Object Metadata (Source Format)

```xml
<?xml version="1.0" encoding="UTF-8"?>
<CustomObject xmlns="http://soap.sforce.com/2006/04/metadata">
    <label>Customer Order</label>
    <pluralLabel>Customer Orders</pluralLabel>
    <nameField>
        <label>Order Number</label>
        <type>AutoNumber</type>
        <displayFormat>ORD-{000000}</displayFormat>
        <startingNumber>1</startingNumber>
    </nameField>
    <deploymentStatus>Deployed</deploymentStatus>
    <sharingModel>Private</sharingModel>
    <enableActivities>true</enableActivities>
    <enableReports>true</enableReports>
    <enableSearch>true</enableSearch>
    <enableHistory>true</enableHistory>
</CustomObject>
```

### Custom Field Metadata Example

```xml
<?xml version="1.0" encoding="UTF-8"?>
<CustomField xmlns="http://soap.sforce.com/2006/04/metadata">
    <fullName>Order_Total__c</fullName>
    <label>Order Total</label>
    <type>Currency</type>
    <precision>18</precision>
    <scale>2</scale>
    <required>false</required>
    <description>Total value of the order including tax</description>
    <inlineHelpText>Sum of all line items plus applicable taxes</inlineHelpText>
</CustomField>
```

## Field Types

### Standard Field Types

| Type | API Type | Storage | Example |
|---|---|---|---|
| Text | `Text` | Up to 255 chars | Name, Code |
| Text Area | `TextArea` | Up to 255 chars | Short descriptions |
| Text Area (Long) | `LongTextArea` | Up to 131,072 chars | Long descriptions |
| Text Area (Rich) | `Html` | Up to 131,072 chars | Formatted content |
| Number | `Number` | 18 digits | Quantity |
| Currency | `Currency` | 18 digits, 0 decimal places | Price, Amount |
| Percent | `Percent` | 18 digits | Discount rate |
| Date | `Date` | — | Start Date |
| Date/Time | `DateTime` | — | Created timestamp |
| Checkbox | `Checkbox` | — | Is Active |
| Picklist | `Picklist` | — | Status, Type |
| Multi-Select Picklist | `MultiselectPicklist` | — | Categories |
| Lookup | `Lookup` | 18-char ID | Parent Account |
| Master-Detail | `MasterDetail` | 18-char ID | Order → Line Item |
| Email | `Email` | 80 chars | Contact email |
| Phone | `Phone` | 40 chars | Phone number |
| URL | `Url` | 255 chars | Website |
| Formula | `(varies by return type)` | Calculated | Full Name, Days Open |
| Roll-Up Summary | `Summary` | Calculated (on master) | Total Line Items |
| External ID | `ExternalId` | Indexed, unique optional | SAP_Order_Number__c |
| Auto Number | `AutoNumber` | System-generated | ORD-000001 |

### Formula Fields

Formulas are calculated in real-time (not stored) and can reference:
- Fields on the same object
- Fields on parent objects (up to 10 levels via relationship)
- System variables (`$User`, `$Organization`, `$Label`, `$Setup`)

```
// Days since case was opened
TODAY() - DATEVALUE(CreatedDate)

// Full mailing address
BillingStreet & BR() & BillingCity & ', ' & BillingState & ' ' & BillingPostalCode

// Conditional logic
IF(Amount > 100000, "Enterprise", IF(Amount > 25000, "Mid-Market", "SMB"))

// Cross-object reference
Account.Owner.Manager.Email
```

> **Warning:** Formula fields count against the **compiled character limit** of 5,000 characters per formula, 3,900 characters of compile size. Cross-object formulas can impact performance on large data volumes.

### Roll-Up Summary Fields

Available only on the **master** side of a master-detail relationship:

| Function | Description | Example |
|---|---|---|
| `COUNT` | Count child records | Number of Line Items |
| `SUM` | Sum a numeric field | Total Amount |
| `MIN` | Minimum value | Earliest Close Date |
| `MAX` | Maximum value | Latest Close Date |

```xml
<CustomField xmlns="http://soap.sforce.com/2006/04/metadata">
    <fullName>Total_Line_Amount__c</fullName>
    <label>Total Line Amount</label>
    <type>Summary</type>
    <summarizedField>Order_Line__c.Amount__c</summarizedField>
    <summaryForeignKey>Order_Line__c.Customer_Order__c</summaryForeignKey>
    <summaryOperation>sum</summaryOperation>
</CustomField>
```

## Relationships

### Lookup Relationship

- **Loose coupling**: Child record can exist without a parent
- No cascade delete (by default; can configure)
- No roll-up summary fields (unless using DLRS or Flow)
- Supports self-relationship (e.g., Account → Parent Account)
- Child record ownership is independent

```
Contact → Account (Lookup)
├── Contact can exist without an Account (AccountId = null)
├── Deleting an Account does NOT delete Contacts (by default)
└── No roll-up summaries on Account from Contact
```

### Master-Detail Relationship

- **Tight coupling**: Child record MUST have a parent
- Cascade delete: Deleting the master deletes all detail records
- Roll-up summary fields available on the master
- Detail record inherits sharing from the master (OWD = "Controlled by Parent")
- Detail record ownership is always the master's owner
- Maximum 2 master-detail relationships per object

```
Order__c → Order_Line__c (Master-Detail)
├── Every Order_Line__c MUST have an Order__c parent
├── Deleting an Order__c deletes all Order_Line__c children
├── Roll-up summaries available: COUNT, SUM, MIN, MAX
└── Order_Line__c sharing = Order__c sharing
```

### Many-to-Many (Junction Object)

Created with a custom object that has two master-detail relationships:

```
Campaign ←── CampaignMember ──→ Contact/Lead
                (Junction)

Custom example:
Course__c ←── Enrollment__c ──→ Student__c
               (Junction)
```

```xml
<!-- Enrollment__c fields -->
<CustomField>
    <fullName>Course__c</fullName>
    <type>MasterDetail</type>
    <referenceTo>Course__c</referenceTo>
    <relationshipName>Enrollments</relationshipName>
</CustomField>
<CustomField>
    <fullName>Student__c</fullName>
    <type>MasterDetail</type>
    <referenceTo>Student__c</referenceTo>
    <relationshipName>Enrollments</relationshipName>
</CustomField>
```

### Hierarchical Relationship

- Only available on the **User** object
- Used for role hierarchy, manager relationships
- Self-referencing lookup

### External Lookup & Indirect Lookup

- **External Lookup**: Standard/custom object → External Object (uses External ID)
- **Indirect Lookup**: External Object → Standard/Custom Object (uses External ID + Indirect Lookup field)

## Special Object Types

### Custom Metadata Types (`__mdt`)

Deployable configuration records — unlike Custom Settings, they are metadata and travel with deployments.

```apex
// Query Custom Metadata (does NOT count against SOQL governor limit)
List<Integration_Setting__mdt> settings = [
    SELECT DeveloperName, Endpoint__c, Timeout__c
    FROM Integration_Setting__mdt
    WHERE Is_Active__c = true
];

// Or use the getInstance method
Integration_Setting__mdt setting = Integration_Setting__mdt.getInstance('SAP_Outbound');
```

> **Best Practice:** Use Custom Metadata Types for configuration that needs to be deployed between environments (API endpoints, feature flags, mapping tables). Use Custom Settings for user/org-specific preferences that admins change in production.

### Custom Settings

| Type | Access Pattern | Use Case |
|---|---|---|
| **Hierarchy** | Org → Profile → User override | Feature toggles, user preferences |
| **List** | Key-value pairs | Tax rates, country codes |

```apex
// Hierarchy Custom Setting — returns value for current user/profile/org
My_Settings__c settings = My_Settings__c.getInstance();
Boolean isFeatureEnabled = settings.Enable_Feature__c;

// List Custom Setting
My_List_Setting__c item = My_List_Setting__c.getInstance('US');
Decimal taxRate = item.Tax_Rate__c;
```

### Platform Events (`__e`)

Pub/sub messaging for event-driven architecture:

```apex
// Publish
Order_Placed__e event = new Order_Placed__e(
    Order_Id__c = orderId,
    Amount__c = totalAmount
);
Database.SaveResult result = EventBus.publish(event);

// Subscribe via Apex trigger
trigger OrderPlacedTrigger on Order_Placed__e (after insert) {
    for (Order_Placed__e event : Trigger.New) {
        // Process the event
    }
}
```

### Big Objects (`__b`)

For storing billions of records with limited query support:

- Only supports `=` and `>`, `>=`, `<`, `<=` on defined index fields
- No triggers, no formula fields, no roll-up summaries
- Async insert only (`Database.insertImmediate()`)
- Use for audit logs, historical data, IoT data

### External Objects (`__x`)

Virtual objects that map to external data sources via Salesforce Connect:

- Data lives outside Salesforce (SAP, Oracle, Heroku Postgres, OData endpoints)
- Queried like regular SOQL but executed against external system in real-time
- Supports indirect lookup and external lookup relationships

## Schema Design Patterns

### 1. Star Schema for Reporting

```
           ┌──────────┐
           │  Account  │
           └─────┬────┘
                 │
    ┌────────────┼────────────┐
    │            │            │
┌───┴────┐  ┌───┴────┐  ┌───┴────────┐
│ Contact│  │  Case  │  │ Opportunity│
└────────┘  └────────┘  └────────────┘
```

### 2. History/Audit Pattern

```
Account ──→ Account_History__c
            ├── Field_Name__c
            ├── Old_Value__c
            ├── New_Value__c
            └── Changed_By__c
```

### 3. Configuration Pattern

```
Integration_Setting__mdt (Custom Metadata Type)
├── DeveloperName: SAP_Outbound
├── Endpoint__c: https://sap.example.com/api
├── Timeout__c: 30000
└── Is_Active__c: true
```

## Data Model Best Practices

### Naming Conventions

| Element | Convention | Example |
|---|---|---|
| Custom Object | Singular noun, PascalCase with underscores | `Customer_Order__c` |
| Custom Field | Descriptive, PascalCase with underscores | `Order_Total__c` |
| Relationship Name | Plural of child object | `Order_Lines` |
| External ID | Prefix with source system | `SAP_Order_Number__c` |
| Junction Object | Concatenation or descriptive | `Course_Enrollment__c` |

### When to Use Which Relationship

| Scenario | Use | Reason |
|---|---|---|
| Child always has a parent | Master-Detail | Cascade delete, sharing inheritance, roll-up summaries |
| Child may be independent | Lookup | Optional parent, independent ownership |
| Multiple parents possible | Two Lookups | A record can have 0-1 of each parent |
| Many-to-many | Junction with 2 Master-Details | Both sides get roll-ups, proper cascading |
| Self-referencing hierarchy | Hierarchical (User) or Self-Lookup | Parent → Child of same type |

### Object Limits

| Limit | Value |
|---|---|
| Custom objects per org | 200 (Enterprise), 2,000 (Unlimited/Performance) |
| Custom fields per object | 500 (standard or custom) |
| Relationships per object | 40 max lookups per object |
| Master-Detail per object | 2 maximum |
| Roll-Up Summary per object | 25 (on master object) |
| External ID fields per object | 25 |
| Index per object | 20 custom indexes |
| Record name max length | 80 characters |

### Indexing and Performance

Salesforce automatically indexes:
- `Id` field
- `Name` field  
- `OwnerId` field
- `CreatedDate` field
- All lookup and master-detail relationship fields
- All `ExternalId` fields
- `RecordTypeId` field

For custom indexes on other fields, contact Salesforce support or use the "Skinny Tables" feature for read-heavy operations.

> **Best Practice:** Design queries to hit indexed fields in WHERE clauses. Avoid leading wildcards (`LIKE '%searchterm'`), negative operators (`!=`, `NOT IN`) on non-indexed fields, and `OR` clauses spanning indexed and non-indexed fields.

## Common Pitfalls

| Pitfall | Impact | Prevention |
|---|---|---|
| Too many custom objects | Complexity, org limits | Reuse standard objects; evaluate if Custom Metadata or custom fields work |
| Wrong relationship type | Can't undo Master-Detail easily | Plan relationships during design; Master-Detail → Lookup conversion exists but with caveats |
| No External IDs for integrations | Duplicate records, no upsert capability | Always add External ID fields for integrated objects |
| Ignoring data volume | Slow queries, SOQL timeouts | Plan indexes, archive old data, use Big Objects or External Objects for historical data |
| Field sprawl | 500 custom field limit, confusing UI | Audit unused fields regularly; use JSON in long text area for flexible schemas (with caveats) |

---

## Further Reading

- [Object Reference for Salesforce](https://developer.salesforce.com/docs/atlas.en-us.object_reference.meta/object_reference/)
- [Custom Metadata Types Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.custommetadatatypes.meta/custommetadatatypes/)
- [Big Objects Implementation Guide](https://developer.salesforce.com/docs/atlas.en-us.bigobjects.meta/bigobjects/)
- [SOQL Performance Best Practices](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/langCon_apex_SOQL_VLSQ.htm)
