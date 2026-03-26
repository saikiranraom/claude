# Flows and Process Automation

## Table of Contents
- [Overview](#overview)
- [Flow Types](#flow-types)
- [Flow Builder Elements](#flow-builder-elements)
- [Screen Flows](#screen-flows)
- [Record-Triggered Flows](#record-triggered-flows)
- [Schedule-Triggered Flows](#schedule-triggered-flows)
- [Platform Event-Triggered Flows](#platform-event-triggered-flows)
- [Autolaunched Flows (No Trigger)](#autolaunched-flows-no-trigger)
- [Flow Subflows](#flow-subflows)
- [Flow Best Practices](#flow-best-practices)
- [Flow Patterns](#flow-patterns)
- [Debugging and Testing Flows](#debugging-and-testing-flows)
- [Invocable Actions](#invocable-actions)
- [Approval Processes](#approval-processes)
- [When to Use Code Instead](#when-to-use-code-instead)

---

## Overview

Salesforce Flow is the primary declarative automation tool. It replaces Process Builder and Workflow Rules, which are retired for new development.

### Automation Tool Evolution

| Generation | Tool | Status |
|---|---|---|
| 1st | Workflow Rules | Retired (no new features) |
| 2nd | Process Builder | Retired (no new features) |
| 3rd | **Flow Builder** | **Active — use this** |
| Code | Apex Triggers | Active — use when Flow insufficient |

## Flow Types

| Type | Trigger | Runs | Use Case |
|---|---|---|---|
| **Screen Flow** | User action (button, page) | Interactive | Guided wizards, forms |
| **Record-Triggered Flow** | Record create/update/delete | Background | Field updates, relate records, notifications |
| **Schedule-Triggered Flow** | Time-based | Background | Scheduled email, follow-up tasks |
| **Platform Event-Triggered** | Platform event | Background | Event-driven automation |
| **Autolaunched Flow** | Called from Apex, other Flows | Background | Reusable logic module |

## Flow Builder Elements

### Logic Elements

| Element | Purpose |
|---|---|
| **Decision** | Branch on conditions (if/else) |
| **Loop** | Iterate over collection |
| **Assignment** | Set variable values |
| **Collection Sort** | Sort a collection |
| **Collection Filter** | Filter collection by criteria |

### Data Elements

| Element | Purpose |
|---|---|
| **Get Records** | Query records (SOQL equivalent) |
| **Create Records** | Insert records |
| **Update Records** | Update records |
| **Delete Records** | Delete records |

### Action Elements

| Element | Purpose |
|---|---|
| **Action** | Invoke Apex, send email, post to Chatter |
| **Subflow** | Call another Flow |
| **Custom Error** | Show an error to block the save |
| **Send Email** | Send email via Email Alert or template |

### Screen Elements

| Element | Purpose |
|---|---|
| **Screen** | Display UI to user |
| **Text** | Display text, input text, long text |
| **Number / Currency** | Numeric input |
| **Date / Date Time** | Date pickers |
| **Picklist** | Single/multi select |
| **Checkbox / Toggle** | Boolean input |
| **Lookup** | Record lookup field |
| **Data Table** | Display records in table |
| **File Upload** | Upload files |
| **Section** | Group fields |

## Screen Flows

```
Start → Screen (Collect Input) → Get Records → Decision →
  [Found] → Update Records → Screen (Confirmation)
  [Not Found] → Screen (Error Message)
```

### Launch Methods
- Lightning page component
- Quick action button
- Utility bar
- Custom tab
- Experience Cloud page
- Apex: `Flow.Interview.myFlowName`

### Screen Flow Example: Case Escalation Wizard

```
Screen 1: "Select Case"
  - Lookup: Case record
  - Picklist: Escalation Reason

Screen 2: "Assign Team"
  - Get Records → Queue (based on reason)
  - Display: Team name and SLA

Screen 3: "Confirm"
  - Display summary
  - Submit button

After Submit:
  - Update Record: Case.OwnerId = Queue.Id
  - Update Record: Case.Priority = 'High'
  - Create Record: Task for follow-up
  - Send Email: Notify team
```

## Record-Triggered Flows

### Timing Options

| Timing | Runs When | Transaction | DML |
|---|---|---|---|
| **Before Save** | Before record saved | Same transaction | Update triggering record only (no DML needed) |
| **After Save** | After record saved | Same transaction | Full DML on other records |
| **After Save (Async)** | After commit | New transaction | Full DML, callouts allowed |

### Before-Save Flow: Set Defaults

```
Trigger: Account — Before Save — Created

Entry Criteria: 
  Account.Industry is null

Assignment:
  $Record.Industry = "Other"
  $Record.Rating = "Warm"
```

> **Best Practice**: Use Before-Save for field defaults and simple calculations. It's the most efficient — no DML statement needed to update the triggering record.

### After-Save Flow: Create Related Records

```
Trigger: Opportunity — After Save — Created

Entry Criteria:
  Opportunity.Amount > 100000

Create Record:
  Task:
    Subject = "High-value opportunity follow-up"
    WhoId = $Record.Contact__c
    WhatId = $Record.Id
    OwnerId = $Record.OwnerId
    ActivityDate = {!$Flow.CurrentDate} + 3

Send Email:
  Email Alert: High_Value_Opp_Notification
  Related Record: $Record.Id
```

### Execution Order

```
1. Validation Rules
2. Before-Save Flows (record-triggered)
3. Before Triggers (Apex)
4. System validation (required fields, unique fields)
5. After Triggers (Apex)
6. Assignment Rules
7. Auto-Response Rules
8. After-Save Flows (record-triggered)
9. Workflow Rules (legacy)
10. Escalation Rules
11. After-Save Flows (async, record-triggered)
```

## Schedule-Triggered Flows

```
Trigger: Runs daily at 8:00 AM

Get Records:
  Object: Opportunity
  Conditions:
    CloseDate < TODAY
    StageName != "Closed Won"
    StageName != "Closed Lost"

Loop over records:
  Assignment:
    Current item → StageName = "Closed Lost"
    Current item → Description += "Auto-closed: past due"
    Add to collection: opportunitiesToUpdate

Update Records: opportunitiesToUpdate
```

> **Warning**: Schedule-Triggered Flows have a limit of 250,000 records per batch. For larger volumes, use Batch Apex.

## Platform Event-Triggered Flows

```
Trigger: Order_Event__e platform event

Get Records:
  Object: Order__c
  Conditions:
    External_Order_Id__c = $Record.Order_Id__c

Decision:
  [Order Found] → Update Records:
    Order__c.Status__c = $Record.Status__c
  [Order Not Found] → Create Records:
    Order__c with event data
```

## Autolaunched Flows (No Trigger)

Reusable flows called from Apex, other Flows, or REST API.

### Call from Apex

```apex
public static void runApprovalFlow(Id recordId, String approverEmail) {
    Map<String, Object> inputs = new Map<String, Object>{
        'recordId' => recordId,
        'approverEmail' => approverEmail
    };
    
    Flow.Interview myFlow = Flow.Interview.createInterview(
        'Approval_Request_Flow', inputs
    );
    myFlow.start();
    
    // Get output variable
    String result = (String) myFlow.getVariableValue('approvalResult');
}
```

### Call via REST API

```bash
POST /services/data/v60.0/actions/custom/flow/My_Autolaunched_Flow
Content-Type: application/json
{
  "inputs": [
    {
      "recordId": "001xx000003DGb2AAG",
      "approverEmail": "manager@example.com"
    }
  ]
}
```

## Flow Subflows

Break complex flows into reusable sub-flows:

```
Main Flow:
  Screen → Collect case details
  Subflow → Validate_Customer (input: accountId, output: isValid, tier)
  Decision →
    [isValid AND tier=Premium] → Subflow → Route_To_Premium_Team
    [isValid AND tier=Standard] → Subflow → Route_To_Standard_Team
    [Not valid] → Screen → Error
```

## Flow Best Practices

| Practice | Description |
|---|---|
| **Bulkify Get/Update** | Collect IDs first, then do one Get/Update — avoid DML in loops |
| **Before Save for field updates** | Most efficient — no extra DML |
| **Use Decision, not multiple Flows** | One Flow with branches vs multiple Flows |
| **Name variables descriptively** | `varAccountId` not `var1` |
| **Add Fault paths** | Handle errors gracefully |
| **Document with descriptions** | Every element should have a description |
| **Limit per-record Flows** | Max 1 before-save and 1 after-save per object per operation |
| **Use Subflows** | Reuse common logic across multiple Flows |
| **Test with Debug** | Use Flow debug before activating |
| **Set entry criteria** | Avoid running on every record change |

### Anti-Patterns

| Anti-Pattern | Impact | Fix |
|---|---|---|
| DML inside a Loop | Governor limit violations | Collect in assignment, DML outside loop |
| Multiple Get Records in Loop | SOQL limit | Get all records before loop, filter in assignment |
| No entry criteria | Flow runs on every save | Add specific conditions |
| No fault handling | Silent failures | Add fault connector with notification |
| Too many flows per object | Hard to debug, order conflicts | Consolidate into fewer flows |

## Debugging and Testing Flows

### Debug Mode

```
Flow Builder → Debug → 
  Set input variables → 
  Run → 
  View execution path, variable values at each step
```

### Test Flows in Apex

```apex
@isTest
static void testRecordTriggeredFlow() {
    // Create record that meets Flow entry criteria
    Account acc = new Account(Name = 'Flow Test Account');
    
    Test.startTest();
    insert acc;
    Test.stopTest();
    
    // Assert the Flow's effect
    Account result = [SELECT Industry, Rating FROM Account WHERE Id = :acc.Id];
    System.assertEquals('Other', result.Industry, 'Flow should default Industry');
}
```

## Invocable Actions

Connect Apex to Flow with `@InvocableMethod` and `@InvocableVariable`:

```apex
public with sharing class AccountEnrichmentAction {
    
    @InvocableMethod(
        label='Enrich Account Data'
        description='Calls external API to enrich account information'
        category='Account'
    )
    public static List<Output> enrichAccounts(List<Input> inputs) {
        List<Output> results = new List<Output>();
        
        for (Input inp : inputs) {
            Output out = new Output();
            
            // Business logic
            Account acc = [SELECT Id, Name, Website 
                          FROM Account 
                          WHERE Id = :inp.accountId 
                          WITH SECURITY_ENFORCED];
            
            if (String.isNotBlank(acc.Website)) {
                out.isEnriched = true;
                out.enrichmentStatus = 'Success';
            } else {
                out.isEnriched = false;
                out.enrichmentStatus = 'No website — cannot enrich';
            }
            
            results.add(out);
        }
        
        return results;
    }
    
    public class Input {
        @InvocableVariable(label='Account ID' required=true)
        public Id accountId;
    }
    
    public class Output {
        @InvocableVariable(label='Is Enriched')
        public Boolean isEnriched;
        
        @InvocableVariable(label='Enrichment Status')
        public String enrichmentStatus;
    }
}
```

## Approval Processes

### Configure in Setup

```
Setup → Approval Processes → New
  Object: Opportunity
  Entry Criteria: Amount > 50000
  Approver: Manager field on Owner
  
  Initial Submission Actions:
    - Field Update: Status = "Pending Approval"
    - Email Alert: Notify approver
  
  Approval Actions:
    - Field Update: Status = "Approved"
    - Field Update: StageName = "Negotiation/Review"
  
  Rejection Actions:
    - Field Update: Status = "Rejected"
    - Email Alert: Notify submitter
```

### Submit from Apex

```apex
Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
req.setObjectId(opp.Id);
req.setSubmitterId(UserInfo.getUserId());
req.setComments('Submitting high-value deal for approval');
req.setNextApproverIds(new List<Id>{ managerId });

Approval.ProcessResult result = Approval.process(req);
System.debug('Approval submitted: ' + result.isSuccess());
```

### Submit from Flow

```
Action: Submit for Approval
  Record ID: $Record.Id
  Submitter ID: $Flow.CurrentRecord.OwnerId
  Comments: "Auto-submitted by Flow"
```

## When to Use Code Instead

| Scenario | Use |
|---|---|
| Simple field update on save | **Flow** (Before Save) |
| Create related record on insert | **Flow** (After Save) |
| Complex multi-object SOQL with aggregates | **Apex** |
| Bulkified trigger logic for 200+ records | **Apex** |
| HTTP callouts with complex error handling | **Apex** |
| Recursive logic or advanced data structures | **Apex** |
| Complex UI with conditional rendering | **LWC** |
| Guided wizard with simple logic | **Flow** (Screen Flow) |

---

## Further Reading

- [Flow Builder in Salesforce Help](https://help.salesforce.com/s/articleView?id=sf.flow.htm)
- [Automate Your Business Processes (Trailhead)](https://trailhead.salesforce.com/content/learn/trails/automate_business_processes)
- [Order of Execution](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_triggers_order_of_execution.htm)
