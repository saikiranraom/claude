# 05 — Declarative Development

## Table of Contents
- [Overview](#overview)
- [Why Declarative First](#why-declarative-first)
- [Validation Rules](#validation-rules)
- [Formula Fields](#formula-fields)
- [Roll-Up Summary Fields](#roll-up-summary-fields)
- [Flows](#flows)
- [Approval Processes](#approval-processes)
- [Assignment Rules and Escalation Rules](#assignment-rules-and-escalation-rules)
- [Page Layouts and Record Types](#page-layouts-and-record-types)
- [Custom Metadata Types for Configuration](#custom-metadata-types-for-configuration)
- [When to Use Code Instead](#when-to-use-code-instead)
- [Common Pitfalls](#common-pitfalls)

---

## Overview

Salesforce provides extensive **declarative (point-and-click)** tools that allow administrators and developers to implement business logic **without writing code**. Declarative solutions are built using the Setup UI, Flow Builder, or metadata XML — they don't require Apex, LWC, or JavaScript.

## Why Declarative First

| Advantage | Explanation |
|---|---|
| **Lower maintenance** | Admins can modify without developer involvement |
| **Automatic upgrades** | Salesforce upgrades declarative features across releases |
| **Easier to audit** | Configuration is visible in Setup, not buried in code |
| **Fewer governor limit issues** | Declarative tools are optimized for the platform |
| **Faster to build** | No compile cycle, no test class requirement |
| **Fewer bugs** | Less surface area for logic errors |

> **Best Practice:** Always evaluate declarative options first. If a requirement can be met with Flows, Validation Rules, Formula Fields, or configuration — use them. Write Apex only when declarative tools are insufficient.

### Decision Matrix: Declarative vs. Code

| Requirement | Declarative Tool | When to Use Code |
|---|---|---|
| Field validation | Validation Rules | Complex cross-object validation requiring queries |
| Calculated field values | Formula Fields | Dynamic calculations needing DML or callouts |
| Summarize child data | Roll-Up Summary Fields | Non-master-detail relationships, complex criteria |
| Automate on record save | Record-Triggered Flows | Complex multi-step processing, callout orchestration |
| User-facing wizards | Screen Flows | Highly dynamic UIs needing LWC |
| Approval workflows | Approval Processes | Custom routing logic beyond hierarchical approval |
| Email notifications | Flow email actions | Complex templating with merge fields from queries |
| Scheduled processing | Scheduled Flows | Batch jobs processing millions of records |
| REST API callouts | Flow HTTP Callout action | Complex auth, retry logic, error handling |

## Validation Rules

Validation rules evaluate a formula expression and **block the save** if the expression evaluates to `true`.

### Syntax and Examples

```
// Require a phone number when lead status is "Qualified"
AND(
    ISPICKVAL(Status, "Qualified"),
    ISBLANK(Phone)
)
Error Message: "Phone number is required for Qualified leads."
Error Location: Phone field

// Prevent closing an opportunity in the past
AND(
    ISCHANGED(StageName),
    ISPICKVAL(StageName, "Closed Won"),
    CloseDate < TODAY()
)
Error Message: "Close date cannot be in the past when marking as Closed Won."

// Cross-object validation: Account must have billing address
AND(
    ISNEW(),
    ISBLANK(Account.BillingStreet)
)
Error Message: "Parent account must have a billing street address."

// Regex pattern: Validate US ZIP code format
AND(
    NOT(ISBLANK(MailingPostalCode)),
    NOT(
        REGEX(MailingPostalCode, "\\d{5}(-\\d{4})?")
    )
)
Error Message: "Mailing postal code must be in 5-digit or ZIP+4 format."
```

### Validation Rule Metadata

```xml
<ValidationRule>
    <fullName>Require_Phone_When_Qualified</fullName>
    <active>true</active>
    <errorConditionFormula>AND(
    ISPICKVAL(Status, &quot;Qualified&quot;),
    ISBLANK(Phone)
)</errorConditionFormula>
    <errorDisplayField>Phone</errorDisplayField>
    <errorMessage>Phone number is required for Qualified leads.</errorMessage>
</ValidationRule>
```

### Validation Rule Best Practices

- **One rule per business requirement** — easier to maintain and debug
- Use `PRIORVALUE()` and `ISCHANGED()` for update-only validation
- Use `$Profile.Name`, `$Permission.Custom_Permission_Name`, or `$User.Id` to bypass validation for integrations or system processes
- Keep formulas under the 5,000-character limit
- Test with bulk data — validation rules fire for every record in a batch

> **Anti-Pattern:** Do NOT use validation rules as a substitute for proper data model design. If a field should always be required, make it required on the field definition, not via a validation rule.

## Formula Fields

Formula fields compute values in real-time from other fields on the same record or related records.

### Common Patterns

```
// Days since creation
TODAY() - DATEVALUE(CreatedDate)

// Business days calculation (approximation)
(5 * (FLOOR((TODAY() - DATEVALUE(CreatedDate)) / 7))) +
MIN(5, MOD(TODAY() - DATEVALUE(CreatedDate), 7))

// Conditional image (using IMAGE function)
IF(Health_Score__c >= 80, 
    IMAGE("/img/samples/color_green.gif", "Healthy", 16, 16),
    IF(Health_Score__c >= 50,
        IMAGE("/img/samples/color_yellow.gif", "At Risk", 16, 16),
        IMAGE("/img/samples/color_red.gif", "Critical", 16, 16)
    )
)

// Hyperlink to related record
HYPERLINK("/" & AccountId, Account.Name, "_blank")

// Cross-object formula (up to 10 relationship spans)
Account.Owner.Manager.Email

// CASE statement for mapping
CASE(StageName,
    "Prospecting", 10,
    "Qualification", 20,
    "Needs Analysis", 40,
    "Proposal", 60,
    "Negotiation", 80,
    "Closed Won", 100,
    "Closed Lost", 0,
    0
)

// TEXT() to convert picklist to text for comparison
IF(TEXT(Status) = "Active", "Yes", "No")

// BLANKVALUE and NULLVALUE
BLANKVALUE(Description, "No description provided")
```

### Formula Limits

| Limit | Value |
|---|---|
| Compiled character size | 5,000 characters |
| Formula return types | Checkbox, Currency, Date, Date/Time, Number, Percent, Text, Time |
| Cross-object spans | 10 relationship levels |
| Compile size limit | 3,900 characters (compiled) |

> **Warning:** Cross-object formulas can cause **formula cascade** performance issues. If Object A has a formula referencing Object B, and Object B has a formula referencing Object C, updates to C can trigger recalculations up the chain. Monitor performance on high-volume objects.

## Roll-Up Summary Fields

Available on the **master** side of a master-detail relationship. They aggregate data from detail records.

| Function | Description | Example Use Case |
|---|---|---|
| `COUNT` | Count of detail records | Number of Contacts on an Account (if M-D) |
| `SUM` | Sum of a numeric field | Total line item amount on an Order |
| `MIN` | Minimum value | Earliest task due date |
| `MAX` | Maximum value | Latest activity date |

### Filter Criteria

Roll-up summaries can include filter criteria:
```
Object: Opportunity (master)
Summarized Object: OpportunityLineItem (detail)
Roll-Up Type: SUM
Field: TotalPrice
Filter: Product2.Family EQUALS "Hardware"
→ Summarizes only Hardware line items
```

### Limitations

- Only works with master-detail relationships
- Max 25 roll-up summary fields per object
- Cannot summarize formula fields
- Cannot summarize long text area, multi-select picklist, or description fields
- Cross-object formula fields in the criteria may cause performance issues

### Alternatives for Non-Master-Detail Relationships

| Tool | Description |
|---|---|
| **Declarative Lookup Rollup Summaries (DLRS)** | Open-source AppExchange package for lookup-based rollups |
| **Flow** | Record-Triggered Flow to calculate and update parent |
| **Apex Trigger** | Custom rollup logic in code |

## Flows

Flows are Salesforce's **primary declarative automation tool**, replacing Workflow Rules and Process Builder (both retired for new creation).

### Flow Types

| Flow Type | Trigger | Use Case |
|---|---|---|
| **Record-Triggered Flow** | Before/After record create, update, delete | Replace triggers for simple logic |
| **Screen Flow** | User clicks a button/action | Guided wizards, data entry forms |
| **Autolaunched Flow** | Called by Apex, REST API, other Flows | Subflows, API-triggered automation |
| **Scheduled Flow** | Runs on a schedule | Periodic data cleanup, reminders |
| **Platform Event–Triggered Flow** | Platform event published | React to async events |

### Record-Triggered Flow: Before Save vs. After Save

| Timing | DML Required? | Cross-Object Updates? | Use Case |
|---|---|---|---|
| **Before Save** | No (direct field update) | No | Update fields on the triggering record |
| **After Save** | Yes (uses separate DML) | Yes | Create/update related records, send email, call subflows |

```
Before Save → Fastest, no DML credit used
After Save → Full DML/SOQL capability, but costs governor limits
```

### Flow Best Practices

1. **Use before-save for field updates on the same record** — no DML consumed
2. **Use after-save for related record operations** — separate transaction context
3. **Avoid DML in loops** — use collection variables and bulk-process
4. **Use Subflows for reusability** — extract common logic into callable subflows
5. **Implement Fault Paths** — handle errors gracefully, not silently
6. **Use Custom Labels and Custom Metadata** for configurable values in Flows
7. **One Flow per object per timing** — avoid multiple Record-Triggered Flows on the same object and timing

### Calling Apex from Flow (Invocable Actions)

```apex
public with sharing class FlowAccountUpdater {
    
    @InvocableMethod(
        label='Update Account Ratings'
        description='Recalculates account ratings based on opportunity data'
        category='Account Management'
    )
    public static List<Result> updateRatings(List<Request> requests) {
        List<Result> results = new List<Result>();
        
        Set<Id> accountIds = new Set<Id>();
        for (Request req : requests) {
            accountIds.add(req.accountId);
        }
        
        Map<Id, Account> accounts = new Map<Id, Account>(
            [SELECT Id, Rating FROM Account WHERE Id IN :accountIds WITH SECURITY_ENFORCED]
        );
        
        // Business logic here...
        
        for (Request req : requests) {
            Result r = new Result();
            r.updatedRating = 'Hot'; // Example
            results.add(r);
        }
        return results;
    }
    
    public class Request {
        @InvocableVariable(label='Account ID' required=true)
        public Id accountId;
    }
    
    public class Result {
        @InvocableVariable(label='Updated Rating')
        public String updatedRating;
    }
}
```

## Approval Processes

Declarative workflow for record approval routing:

```
Submission → Initial Approvers → (Approve/Reject) → Final Approvers → (Approve/Reject) → Final Actions
```

### Components

| Component | Purpose |
|---|---|
| **Entry Criteria** | Which records can be submitted (e.g., Amount > $100,000) |
| **Approval Steps** | Sequential or parallel approver assignments |
| **Approver Assignment** | User, queue, manager, related user field |
| **Approval Actions** | Field updates, email alerts, outbound messages on approve |
| **Rejection Actions** | Field updates, email alerts on reject |
| **Recall Actions** | Actions when submission is recalled |

> **Best Practice:** Use a `Status__c` field (or the standard `Approval` field) locked via page layout or field-level security during the approval process. Use email alerts to notify approvers and submitters.

## Assignment Rules and Escalation Rules

### Lead Assignment Rules
- Route incoming leads to users or queues based on criteria
- Only one active assignment rule at a time
- Can be triggered by Lead creation (UI, API, Web-to-Lead)

### Case Assignment Rules
- Route cases to users or queues based on criteria
- Triggered on Case creation and optionally on edit
- Evaluated top-to-bottom; first matching rule wins

### Case Escalation Rules
- Escalate cases based on time criteria (age, time since last modified)
- Actions: reassign, notify, field update
- Evaluated based on business hours

## Page Layouts and Record Types

### Page Layouts
Control the visual arrangement of fields, sections, related lists, and buttons on a record page:
- Which fields appear and in what order
- Which fields are required or read-only (UI only — not enforced in API)
- Related list configuration
- Custom button/link placement

### Record Types
Offer different page layouts, picklist values, and business processes per record type:

```xml
<RecordType>
    <fullName>B2B_Account</fullName>
    <label>B2B Account</label>
    <active>true</active>
    <description>For business-to-business accounts</description>
    <picklistValues>
        <picklist>Industry</picklist>
        <values>
            <fullName>Technology</fullName>
            <default>false</default>
        </values>
        <values>
            <fullName>Manufacturing</fullName>
            <default>false</default>
        </values>
    </picklistValues>
</RecordType>
```

> **Best Practice:** Use Record Types when you need different page layouts, picklist values, or business processes for the same object. Don't use them just for reporting segmentation — use a picklist field instead.

## Custom Metadata Types for Configuration

Custom Metadata Types store configuration that deploys with metadata:

```apex
// Retrieve settings (does NOT count against SOQL limit)
Map<String, Integration_Setting__mdt> settingsMap = 
    Integration_Setting__mdt.getAll();

Integration_Setting__mdt sapSetting = 
    Integration_Setting__mdt.getInstance('SAP_Outbound');

// Use in validation rules and formulas via $CustomMetadata
// $CustomMetadata.Integration_Setting__mdt.SAP_Outbound.Endpoint__c
```

### Use Cases

| Use Case | Example |
|---|---|
| Integration endpoints | Endpoint URLs, timeouts, retry counts |
| Feature flags | Enable/disable features by environment |
| Mapping tables | Picklist value → external system code |
| Business rules | Threshold values, notification recipients |
| Error messages | Configurable error text per locale |

## When to Use Code Instead

| Scenario | Why Code Is Needed |
|---|---|
| Complex multi-object queries with aggregation | SOQL capabilities beyond Flow's Get Records |
| External API callouts with custom auth | Named Credentials + Apex for complex OAuth flows |
| Record locking / `FOR UPDATE` | Not available declaratively |
| Batch processing of millions of records | Batch Apex scales better than Scheduled Flows |
| Complex string parsing / regex | Apex provides full regex support |
| Unit of Work pattern across many objects | Apex provides DML rollback control |
| Custom REST/SOAP API endpoints | Exposing data to external systems |
| EventBus replay and error handling | Platform Event subscribers with retry logic |

## Common Pitfalls

| Pitfall | Impact | Prevention |
|---|---|---|
| Multiple automations on the same object | Order-of-execution conflicts, recursion | Consolidate: one Flow per object per timing |
| Flow DML in loops | Governor limit exhaustion | Use collection variables and bulk elements |
| No fault handling in Flows | Silent failures, lost data | Add Fault connectors to every Flow element that can fail |
| Over-complex Flows | Hard to maintain, debug, test | Break into Subflows; if Flow exceeds ~20 elements, consider Apex |
| Validation rules blocking system processes | Integrations and data loads fail | Add bypass conditions using `$User`, `$Permission`, or Custom Metadata |

---

## Further Reading

- [Salesforce Flow Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.automate.meta/automate/)
- [Validation Rules](https://help.salesforce.com/s/articleView?id=sf.fields_defining_field_validation_rules.htm)
- [Formula Fields](https://help.salesforce.com/s/articleView?id=sf.customize_formuladef.htm)
- [Trailhead: Flow Builder](https://trailhead.salesforce.com/content/learn/trails/automate_business_processes)
