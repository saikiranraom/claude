# Configuration and Setup

## Table of Contents
- [Setup Overview](#setup-overview)
- [User Management](#user-management)
- [Organization Settings](#organization-settings)
- [Object and Field Configuration](#object-and-field-configuration)
- [Page Layouts and Record Types](#page-layouts-and-record-types)
- [Lightning App Builder](#lightning-app-builder)
- [Email Configuration](#email-configuration)
- [Data Management](#data-management)
- [Custom Metadata and Custom Settings](#custom-metadata-and-custom-settings)
- [Monitoring and Health Check](#monitoring-and-health-check)
- [Key Setup Paths](#key-setup-paths)

---

## Setup Overview

Access Setup from the gear icon (⚙) in Lightning Experience. Setup is organized into:

| Category | Key Areas |
|---|---|
| **Administration** | Users, Profiles, Permission Sets, Data Management |
| **Platform Tools** | Objects, Fields, Flows, Apex, Lightning, APIs |
| **Settings** | Company Info, Security, Identity, Notifications |
| **Feature Settings** | Sales, Service, Marketing, Communities |

> **Tip**: Use the Quick Find box to search for any Setup page by name.

## User Management

### Profiles

Profiles define baseline access. Every user must have exactly one profile.

| Default Profile | Typical Use |
|---|---|
| System Administrator | Full access — org admins |
| Standard User | Standard CRM access |
| Minimum Access - Salesforce | Baseline — combine with permission sets |
| Custom profiles | Org-specific — clone from Standard |

> **Best Practice**: Use the "Minimum Access" profile as default and grant all additional permissions via Permission Sets and Permission Set Groups.

### Permission Sets and Groups

```
Setup → Permission Sets → New
  Label: "Case Manager Permissions"
  License: Salesforce
  
  Permissions:
    Object Settings → Case: Read, Create, Edit, Delete
    Object Settings → Knowledge: Read
    Field Permissions → Case.Internal_Notes__c: Read, Edit
    System Permissions → Manage Cases
    
Setup → Permission Set Groups → New
  Label: "Service Agent"
  Permission Sets:
    - Case Manager Permissions
    - Knowledge User Permissions
    - Omni-Channel Agent Permissions
  Muting Permission Set:
    - Mute: Delete on Case (restrict from one included set)
```

### User Creation

```
Setup → Users → New User
  Required Fields:
    - First Name / Last Name
    - Email
    - Username (globally unique, email format)
    - Alias
    - Profile
    - Role (for sharing)
    - License Type (Salesforce, Platform, Community, etc.)
```

## Organization Settings

### Company Information

```
Setup → Company Information
  - Org Name, Address, Phone
  - Default Locale, Language, Currency
  - Fiscal Year settings
  - Used licenses vs. available
```

### Business Hours

```
Setup → Business Hours
  - Define operating hours per time zone
  - Used by Entitlement Processes, Escalation Rules, Milestones
```

### Holidays

```
Setup → Holidays
  - Excluded from business hours calculations
  - Used by case auto-response and escalation
```

## Object and Field Configuration

### Custom Objects

```
Setup → Object Manager → Create → Custom Object
  Label: "Service Contract"
  API Name: Service_Contract__c (auto-generated)
  
  Options:
    ☑ Allow Reports
    ☑ Allow Activities
    ☑ Track Field History
    ☑ Allow in Chatter Groups
    ☑ Allow Search
    ☑ Allow Sharing
    ☑ Allow Bulk API Access
    ☑ Allow Streaming API Access
    
  Deployment Status: Deployed
  
  Tab: Create a Lightning tab with an icon
```

### Field Types Reference

| Type | Use Case | Considerations |
|---|---|---|
| Text | Short text (up to 255) | Encrypted text available |
| Text Area (Long) | Up to 131,072 characters | Not searchable |
| Text Area (Rich) | Formatted text with images | Up to 131,072 characters |
| Number | Integer or decimal | Up to 18 digits |
| Currency | Money values | Respects org currency settings |
| Percent | Percentages | Stored as decimal |
| Date | Date only | No time component |
| Date/Time | Date + time | Stored in UTC |
| Checkbox | Boolean | true/false only |
| Picklist | Single select | Global or local value set |
| Multi-Select Picklist | Multiple select | Semicolon delimited storage |
| Lookup | Reference to another record | Optional relationship |
| Master-Detail | Strong parent-child | Cascade delete, roll-ups |
| Formula | Calculated value | Read-only, cross-object |
| Roll-Up Summary | Aggregate child data | Master-Detail only |
| Auto-Number | Sequential ID | Format: PREFIX-{00000} |
| External Lookup | Reference to External Object | Salesforce Connect |

### Validation Rules

```
Setup → Object Manager → [Object] → Validation Rules → New

Rule Name: Require_Phone_For_Customers
Active: true

Error Condition Formula:
  AND(
    ISPICKVAL(Type, 'Customer'),
    ISBLANK(Phone)
  )

Error Message: "Phone number is required for Customer accounts."
Error Location: Field (Phone)
```

### Formula Fields

```
// Cross-object formula (Contact's Account Industry)
Account.Industry

// Days since creation
TODAY() - DATEVALUE(CreatedDate)

// Conditional text
IF(
  Amount > 100000,
  "Enterprise",
  IF(Amount > 25000, "Mid-Market", "SMB")
)

// NULL handling
BLANKVALUE(Custom_Field__c, "Not Set")
IF(ISBLANK(Email), "No Email", Email)
```

## Page Layouts and Record Types

### Page Layouts

```
Setup → Object Manager → [Object] → Page Layouts

Sections:
  - Account Information (2-column)
  - Contact Details (2-column)
  - System Information (2-column)

Fields:
  - Drag fields to sections
  - Set Required / Read-Only per layout
  - Remove fields to hide from layout (not delete)

Related Lists:
  - Contacts, Opportunities, Cases, etc.
  - Configure columns, sort, filter

Quick Actions:
  - New Contact, New Opportunity, Log a Call, etc.
```

### Record Types

```
Setup → Object Manager → [Object] → Record Types → New

Record Type: B2B Account
  - Active: Yes
  - Page Layout Assignment: B2B Account Layout
  - Picklist Values: Filter to relevant values
  
Record Type: B2C Account
  - Active: Yes
  - Page Layout Assignment: B2C Account Layout
  - Picklist Values: Filter to retail values
```

Record types control:
- Which page layout a user sees
- Which picklist values are available
- Which business process (Lead, Opportunity, Case, Solution)

## Lightning App Builder

### Lightning App

```
Setup → App Manager → New Lightning App
  App Name: "Service Console"
  Navigation Style: Console
  Utility Bar Items: History, Notes, Omni-Channel
  Navigation Items: Cases, Accounts, Contacts, Reports
  Profiles: Service Agent Profile, System Administrator
```

### Lightning Record Page

```
Setup → Object Manager → [Object] → Lightning Record Pages → New

Template: Header and Two Columns
Components:
  - Record Detail (field sections)
  - Related Lists (single or multiple)
  - Highlights Panel
  - Path / Kanban
  - Custom LWC components
  - Tabs (group related info)
  - Rich Text (static instructions)

Activation:
  - Org Default
  - App Default
  - App + Record Type + Profile specific
```

## Email Configuration

### Organization-Wide Email Addresses

```
Setup → Organization-Wide Email Addresses
  Display Name: Support Team
  Email: support@company.com
  Used for: Email alerts, templates, Apex email
```

### Email Templates

```
Setup → Email Templates
  Types: Text, HTML, Custom, Visualforce, Lightning
  
  Merge Fields: {!Account.Name}, {!Contact.FirstName}
  
  Folder: Public Email Templates / Private
```

### Email Alerts (Workflow Actions)

```
Setup → Email Alerts → New
  Description: Notify Owner on High Priority Case
  Email Template: Case_High_Priority_Notification
  Recipients: Case Owner, Account Owner
  From: Organization-Wide Email Address
```

## Data Management

### Data Import Wizard

```
Setup → Data Import Wizard
  - Accounts & Contacts (up to 50,000 records)
  - Leads
  - Custom Objects
  - Matching: By Name, Email, or External ID
  - Action: Insert, Update, Upsert
```

### Data Loader

```bash
# CLI data loader (or desktop app)
# Export
sf data export tree --query "SELECT Id, Name FROM Account" --output-dir export/

# Import
sf data import tree --files export/Account.json --target-org my-org

# Bulk upsert
sf data upsert bulk --sobject Account --file accounts.csv --external-id External_Id__c
```

### Duplicate Management

```
Setup → Duplicate Rules → New
  Object: Lead
  Matching Rule: Standard Lead Matching Rule
  Actions:
    On Create: Alert (allow save with warning)
    On Edit: Block (prevent duplicate)
  Report: Duplicate Record Sets
```

## Custom Metadata and Custom Settings

### Custom Metadata Types

```
Setup → Custom Metadata Types → New
  Label: Integration Setting
  API Name: Integration_Setting__mdt
  
  Fields:
    - Endpoint__c (URL)
    - Timeout__c (Number)
    - Active__c (Checkbox)
    - Batch_Size__c (Number)

Records:
  - SAP_Production: https://sap.example.com, 30000, true, 200
  - SAP_Sandbox: https://sap-dev.example.com, 60000, true, 50
```

```apex
// Query custom metadata (no SOQL governor limit count)
Integration_Setting__mdt setting = Integration_Setting__mdt.getInstance('SAP_Production');
String endpoint = setting.Endpoint__c;
Integer timeout = (Integer) setting.Timeout__c;
```

### Custom Settings (Hierarchy)

```
Setup → Custom Settings → New
  Label: Feature Flags
  Setting Type: Hierarchy (user/profile/org level)
  
  Fields:
    - Enable_Advanced_Search__c (Checkbox)
    - Max_Export_Records__c (Number)
```

```apex
Feature_Flags__c flags = Feature_Flags__c.getInstance();
// Returns: User-level → Profile-level → Org-level default
Boolean advancedSearch = flags.Enable_Advanced_Search__c;
```

## Monitoring and Health Check

### Security Health Check

```
Setup → Health Check
  - Scores org security settings against Salesforce baseline
  - Password policies, session settings, network access
  - Clickable findings link to Setup pages for remediation
```

### Setup Audit Trail

```
Setup → Setup Audit Trail
  - Last 6 months of Setup changes
  - Who changed what, when
  - Download full history as CSV
```

### Debug Logs

```
Setup → Debug Logs → New
  Traced Entity: User or Apex Class
  Start/End Date
  
  Log Levels:
    Apex Code: FINE / DEBUG / INFO
    Database: INFO
    Callout: INFO
    System: DEBUG
    Workflow: INFO
```

### Login History

```
Setup → Login History
  - Last 6 months of login attempts
  - IP address, browser, status (Success/Failed)
  - Export to CSV
```

## Key Setup Paths

| Feature | Setup Path |
|---|---|
| Users | Setup → Users |
| Profiles | Setup → Profiles |
| Permission Sets | Setup → Permission Sets |
| Permission Set Groups | Setup → Permission Set Groups |
| Object Manager | Setup → Object Manager |
| Flows | Setup → Flows |
| Apex Classes | Setup → Apex Classes |
| Custom Metadata | Setup → Custom Metadata Types |
| Named Credentials | Setup → Named Credentials |
| Remote Site Settings | Setup → Remote Site Settings |
| Auth Providers | Setup → Auth. Providers |
| Connected Apps | Setup → App Manager |
| Platform Events | Setup → Platform Events |
| Change Data Capture | Setup → Change Data Capture |
| Email Templates | Setup → Email Templates |
| Sharing Rules | Setup → Sharing Settings |
| Custom Labels | Setup → Custom Labels |
| Debug Logs | Setup → Debug Logs |
| Deployment Status | Setup → Deployment Status |
| Installed Packages | Setup → Installed Packages |

---

## Further Reading

- [Salesforce Admin Guide](https://help.salesforce.com/s/articleView?id=sf.admin_guide.htm)
- [Lightning Experience Customization](https://help.salesforce.com/s/articleView?id=sf.lex_customization.htm)
- [Object Reference](https://developer.salesforce.com/docs/atlas.en-us.object_reference.meta/object_reference/)
