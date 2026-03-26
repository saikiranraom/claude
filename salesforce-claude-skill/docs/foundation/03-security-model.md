# 03 — Security Model

## Table of Contents
- [Overview](#overview)
- [Security Layers](#security-layers)
- [Organization-Level Security](#organization-level-security)
- [Object-Level Security (CRUD)](#object-level-security-crud)
- [Field-Level Security (FLS)](#field-level-security-fls)
- [Record-Level Security](#record-level-security)
- [Permission Sets and Permission Set Groups](#permission-sets-and-permission-set-groups)
- [Sharing Model in Depth](#sharing-model-in-depth)
- [Enforcing Security in Code](#enforcing-security-in-code)
- [Security Best Practices](#security-best-practices)
- [Common Pitfalls](#common-pitfalls)

---

## Overview

Salesforce security operates on a **principle of least privilege** with multiple additive layers. Security is never subtractive — you start with no access and grant it upward. The model controls:

1. **Who can log in** (Organization)
2. **What objects they can access** (Object CRUD)
3. **What fields they can see** (Field-Level Security)
4. **Which records they can see** (Record-Level Security / Sharing)

## Security Layers

```
┌─────────────────────────────────────────────────────┐
│  Layer 1: Organization Security                     │
│  Login IP ranges, login hours, password policies,   │
│  session settings, My Domain, MFA                   │
├─────────────────────────────────────────────────────┤
│  Layer 2: Object-Level Security (CRUD)              │
│  Create, Read, Update, Delete per object            │
│  via Profiles and Permission Sets                   │
├─────────────────────────────────────────────────────┤
│  Layer 3: Field-Level Security (FLS)                │
│  Visible / Read-Only per field per profile/perm set │
├─────────────────────────────────────────────────────┤
│  Layer 4: Record-Level Security (Sharing)           │
│  OWD → Role Hierarchy → Sharing Rules →             │
│  Manual Sharing → Teams → Apex Managed Sharing      │
└─────────────────────────────────────────────────────┘
```

## Organization-Level Security

### Login and Authentication

| Control | Purpose | Where to Configure |
|---|---|---|
| **My Domain** | Custom login URL, blocks generic URLs | Setup → My Domain |
| **Login IP Ranges** | Restrict login to specific IP ranges | Profile → Login IP Ranges |
| **Login Hours** | Restrict when users can log in | Profile → Login Hours |
| **Password Policies** | Complexity, expiration, history | Setup → Password Policies |
| **Session Settings** | Timeout, lock after inactivity | Setup → Session Settings |
| **MFA (Multi-Factor Authentication)** | Required since Feb 2022 | Setup → Identity Verification |
| **Single Sign-On (SSO)** | Delegate auth to external IdP | Setup → Single Sign-On Settings |

### Session Security

```
Setup → Session Settings:
- Session timeout: 2 hours (default)
- Lock sessions to IP: Recommended for high-security orgs
- Enable clickjack protection: Always enabled for Lightning
- Enable Content Security Policy: Recommended
- Require HttpOnly attribute: Yes (prevents JavaScript cookie access)
```

> **Best Practice:** Enable MFA for all users. Use SSO via SAML 2.0 or OpenID Connect for enterprise deployments. Restrict Login IP Ranges on profiles for internal users.

## Object-Level Security (CRUD)

CRUD (Create, Read, Update, Delete) permissions are granted per object via **Profiles** or **Permission Sets**.

| Permission | Controls |
|---|---|
| **Create** | Insert new records |
| **Read** | View records (subject to sharing) |
| **Edit** | Update existing records |
| **Delete** | Remove records (moves to Recycle Bin) |
| **View All** | Read all records regardless of sharing |
| **Modify All** | Read/Edit/Delete all records + transfer ownership |

### Profile-Based (Baseline)

Every user has exactly **one** Profile. The profile sets the baseline:

```
Standard User Profile:
├── Account: CRUD (no View All, no Modify All)
├── Contact: CRUD
├── Opportunity: CRUD
├── Custom_Object__c: No access (by default)
└── ... (other objects)
```

> **Warning:** Salesforce is moving away from profile-based permissions toward permission sets. Since Spring '24, enhanced permission set-based assignments are the recommended path. Minimize profile customization; use permission sets for all granular access.

### Permission Set-Based (Additive)

Permission sets **add** permissions on top of the profile. They never remove access.

```xml
<?xml version="1.0" encoding="UTF-8"?>
<PermissionSet xmlns="http://soap.sforce.com/2006/04/metadata">
    <label>Customer Order Manager</label>
    <description>Grants CRUD on Customer Order and related objects</description>
    <objectPermissions>
        <object>Customer_Order__c</object>
        <allowCreate>true</allowCreate>
        <allowRead>true</allowRead>
        <allowEdit>true</allowEdit>
        <allowDelete>true</allowDelete>
        <viewAllRecords>false</viewAllRecords>
        <modifyAllRecords>false</modifyAllRecords>
    </objectPermissions>
    <fieldPermissions>
        <field>Customer_Order__c.Order_Total__c</field>
        <readable>true</readable>
        <editable>false</editable>
    </fieldPermissions>
</PermissionSet>
```

## Field-Level Security (FLS)

FLS controls visibility and editability of individual fields per profile/permission set.

| FLS Setting | User Can See | User Can Edit |
|---|---|---|
| **Visible + Editable** | Yes | Yes |
| **Visible + Read-Only** | Yes | No |
| **Not Visible** | No | No |

### FLS in the UI vs. Code

- **UI (Lightning Experience)**: FLS is automatically enforced. Users can't see fields they don't have access to on page layouts.
- **Apex code**: FLS is **NOT automatically enforced**. You must enforce it explicitly.
- **LWC base components** (`lightning-record-form`, `lightning-record-view-form`): FLS is automatically enforced.
- **Wire adapters** (`getRecord`, `getFieldValue`): FLS is automatically enforced.
- **Imperative Apex** (`@AuraEnabled` methods): FLS is NOT automatically enforced — you must enforce it.

> **Warning:** This is the #1 security vulnerability in custom Salesforce code. Apex runs in system context by default (ignoring FLS/CRUD). You MUST explicitly enforce it.

## Record-Level Security

Record-level security (sharing) controls **which records** a user can see, independent of object-level CRUD.

### Organization-Wide Defaults (OWD)

OWD is the **baseline** record access for each object. It defines the most restrictive level, then other mechanisms open access.

| OWD Setting | Default Access |
|---|---|
| **Private** | Owner + users above in role hierarchy |
| **Public Read Only** | All users can view, only owner can edit |
| **Public Read/Write** | All users can view and edit |
| **Public Read/Write/Transfer** | Add transfer capability (Lead, Case) |
| **Controlled by Parent** | Detail inherits master's sharing (Master-Detail only) |
| **Public Full Access** | View, edit, transfer, report (Campaign only) |

```
Setup → Sharing Settings → Organization-Wide Defaults

Typical Configuration:
├── Account: Private
├── Contact: Controlled by Parent (via AccountId)
├── Opportunity: Private
├── Case: Private
├── Lead: Public Read/Write/Transfer
└── Custom_Object__c: Private
```

> **Best Practice:** Set OWD to **Private** for objects with sensitive data, then use sharing rules to open access. Setting OWD to Public Read/Write disables sharing rule evaluation for that object, which improves performance but removes granular access control.

### Role Hierarchy

The role hierarchy **automatically grants upward access** when OWD is Private or Public Read Only:

```
CEO
├── VP Sales
│   ├── Sales Manager West
│   │   ├── Sales Rep 1
│   │   └── Sales Rep 2
│   └── Sales Manager East
│       ├── Sales Rep 3
│       └── Sales Rep 4
└── VP Support
    └── Support Manager
        ├── Support Agent 1
        └── Support Agent 2
```

A **VP Sales** can see all records owned by Sales Managers and Reps beneath them. A **Sales Rep** can only see their own records.

> **Note:** Role hierarchy access can be disabled per object:  
> Setup → Sharing Settings → [Object] → Grant Access Using Hierarchies (uncheck).  
> This is useful for HR case objects where managers shouldn't see subordinate cases.

### Sharing Rules

Sharing rules **extend access** beyond OWD and role hierarchy:

| Type | Based On | Example |
|---|---|---|
| **Owner-Based** | Record owner's role/group | "Share accounts owned by Sales West with Sales East (Read Only)" |
| **Criteria-Based** | Field values on the record | "Share cases where Priority = High with All Internal Users (Read/Write)" |
| **Guest User Rules** | For unauthenticated Experience Cloud users | "Share published Knowledge Articles with Guest Users" |

```xml
<!-- Criteria-based sharing rule metadata -->
<SharingCriteriaRule>
    <fullName>High_Priority_Cases</fullName>
    <label>High Priority Cases</label>
    <accessLevel>Edit</accessLevel>
    <sharedTo>
        <group>All_Support_Managers</group>
    </sharedTo>
    <criteriaItems>
        <field>Priority</field>
        <operation>equals</operation>
        <value>High</value>
    </criteriaItems>
</SharingCriteriaRule>
```

### Manual Sharing

Users can manually share individual records with other users, groups, or roles via the "Sharing" button on a record.

### Apex Managed Sharing

Programmatic sharing for complex scenarios that declarative rules can't handle:

```apex
public with sharing class CustomSharingService {
    
    public static void shareRecordWithUser(Id recordId, Id userId, String accessLevel) {
        // Create a share record
        Customer_Order__Share shareRecord = new Customer_Order__Share();
        shareRecord.ParentId = recordId;        // The record to share
        shareRecord.UserOrGroupId = userId;      // Who to share with
        shareRecord.AccessLevel = accessLevel;   // 'Read' or 'Edit'
        shareRecord.RowCause = Schema.Customer_Order__Share.RowCause.Manual;
        
        Database.SaveResult result = Database.insert(shareRecord, false);
        if (!result.isSuccess()) {
            for (Database.Error err : result.getErrors()) {
                System.debug(LoggingLevel.ERROR, 'Sharing error: ' + err.getMessage());
            }
        }
    }
}
```

> **Note:** Share objects (`__Share`) only exist when OWD is Private or Public Read Only. If OWD is Public Read/Write, the share table doesn't exist for that object.

### Team Sharing

- **Account Teams**: Share accounts with team members (Sales Rep, Executive Sponsor, etc.)
- **Opportunity Teams**: Share opportunities with team members
- **Case Teams**: Share cases with team members

### Territory Management

Enterprise Territory Management provides:
- Territory hierarchies independent of role hierarchy
- Territory-based record assignment rules
- Users can belong to multiple territories
- Useful for complex sales organizations with overlapping territories

## Permission Sets and Permission Set Groups

### Permission Sets

A permission set is a **collection of permissions** that can be assigned to users regardless of their profile:

```apex
// Query a user's effective permissions
List<PermissionSetAssignment> assignments = [
    SELECT PermissionSet.Name, PermissionSet.Label
    FROM PermissionSetAssignment
    WHERE AssigneeId = :userId
];
```

### Permission Set Groups

Groups multiple permission sets into a logical unit:

```xml
<PermissionSetGroup xmlns="http://soap.sforce.com/2006/04/metadata">
    <label>Sales Manager Access</label>
    <description>All permissions needed for the Sales Manager role</description>
    <permissionSets>
        <permissionSet>Account_Manager</permissionSet>
        <permissionSet>Opportunity_Manager</permissionSet>
        <permissionSet>Report_Builder</permissionSet>
    </permissionSets>
    <status>Updated</status>
</PermissionSetGroup>
```

### Muting Permission Sets

Muting permission sets **remove specific permissions** from a Permission Set Group. This is the ONLY way to subtract permissions:

```
Permission Set Group: Sales Manager Access
├── Includes: Account_Manager (CRUD on Account)
├── Includes: Opportunity_Manager (CRUD on Opportunity)
└── Muting PS: Block_Account_Delete (removes Delete on Account)
```

## Enforcing Security in Code

### SOQL: `WITH SECURITY_ENFORCED`

```apex
// FLS is enforced — throws an exception if user lacks field access
List<Account> accounts = [
    SELECT Id, Name, AnnualRevenue, Industry
    FROM Account
    WHERE Industry = 'Technology'
    WITH SECURITY_ENFORCED
];
// If user can't see AnnualRevenue, this throws System.QueryException
```

### Apex: `Security.stripInaccessible()`

```apex
// Silently strips fields the user can't access (no exception thrown)
List<Account> accounts = [SELECT Id, Name, AnnualRevenue FROM Account];
SObjectAccessDecision decision = Security.stripInaccessible(
    AccessType.READABLE, accounts
);
List<Account> sanitizedAccounts = decision.getRecords();
// sanitizedAccounts will not include AnnualRevenue if user lacks FLS
```

### Manual CRUD Check

```apex
// Explicit CRUD check before DML
if (!Schema.sObjectType.Account.isCreateable()) {
    throw new SecurityException('Insufficient privileges to create Account records.');
}
if (!Schema.sObjectType.Account.fields.Name.isCreateable()) {
    throw new SecurityException('Insufficient privileges to set Account Name.');
}
```

### LWC: Automatic Enforcement

```javascript
// lightning-record-form automatically enforces FLS
// Fields the user can't see won't render
import { LightningElement, api } from 'lwc';
export default class AccountForm extends LightningElement {
    @api recordId;
    objectApiName = 'Account';
    fields = ['Name', 'Industry', 'AnnualRevenue']; // FLS applied automatically
}
```

### Sharing Enforcement via `with sharing`

```apex
// with sharing: Respects sharing rules and OWD (default recommended)
public with sharing class AccountService {
    public List<Account> getAccounts() {
        return [SELECT Id, Name FROM Account]; // Only records user can see
    }
}

// without sharing: Ignores sharing rules (system-level access)
// USE ONLY when business logic requires it (e.g., rollup calculations, 
// system integrations, platform event handlers)
public without sharing class AccountRollupService {
    public void recalculateRollups(Set<Id> accountIds) {
        // Needs to see all child records regardless of who runs it
    }
}

// inherited sharing: Inherits the sharing context of the caller
// USE for utility classes that should respect whatever context calls them
public inherited sharing class QueryUtility {
    public static List<SObject> queryRecords(String query) {
        return Database.query(query);
    }
}
```

> **Warning:** If you omit the sharing keyword entirely, Apex defaults to `without sharing` — this is a security vulnerability. **Always explicitly declare sharing.**

## Security Best Practices

1. **Always use `with sharing`** unless you have a documented reason for `without sharing`
2. **Always enforce FLS** using `WITH SECURITY_ENFORCED` or `Security.stripInaccessible()`
3. **Use Permission Sets** instead of Profile modifications for granular access
4. **Set OWD to Private** as the default, then open access with sharing rules
5. **Never hard-code user/profile IDs** for security checks — use permission sets or custom permissions
6. **Use Custom Permissions** for feature-gating logic in Apex:
   ```apex
   if (FeatureManagement.checkPermission('Enable_Premium_Features')) {
       // Grant access to premium functionality
   }
   ```
7. **Use Named Credentials** for all external callouts — never store credentials in code or custom settings
8. **Sanitize user input** in dynamic SOQL — use bind variables, never string concatenation:
   ```apex
   // SECURE: Bind variable
   String searchTerm = userInput;
   List<Account> results = [SELECT Id, Name FROM Account WHERE Name = :searchTerm];
   
   // INSECURE: String concatenation (SOQL injection vulnerability!)
   // String query = 'SELECT Id FROM Account WHERE Name = \'' + userInput + '\'';
   ```
9. **Enable Shield Platform Encryption** for sensitive fields (SSN, financial data)
10. **Audit regularly** using Setup Audit Trail, Login History, and Field History Tracking

## Common Pitfalls

| Pitfall | Impact | Prevention |
|---|---|---|
| Omitting sharing keyword on Apex class | Defaults to `without sharing` — security bypass | Always declare `with sharing` |
| Using profile cloning for access | Hundreds of profiles, unmanageable | Use 1-3 profiles + permission sets |
| Not enforcing FLS in Apex | Data leakage, AppExchange rejection | Use `WITH SECURITY_ENFORCED` everywhere |
| OWD set to Public for sensitive objects | All users see all records | Use Private OWD + sharing rules |
| Hard-coded IDs for permission checks | Breaks across environments | Use Custom Permissions or queries |
| Storing API keys in custom settings | Visible to admins, not encrypted at rest | Use Named Credentials + External Credentials |
| Over-using `View All` / `Modify All` | Bypasses sharing model entirely | Grant only when business-critical |

---

## Further Reading

- [Salesforce Security Guide](https://developer.salesforce.com/docs/atlas.en-us.securityImplGuide.meta/securityImplGuide/)
- [Sharing Architecture Guide (Architect Resource)](https://architect.salesforce.com/fundamentals/data-access)
- [Trailhead: Platform Security](https://trailhead.salesforce.com/content/learn/modules/data_security)
- [Permission Set Groups](https://help.salesforce.com/s/articleView?id=sf.perm_set_groups.htm)
- [CRUD and FLS Enforcement](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_security_sharing_chapter.htm)
