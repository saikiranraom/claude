# 01 — Salesforce Platform Architecture

## Table of Contents
- [Overview](#overview)
- [Multi-Tenant Architecture](#multi-tenant-architecture)
- [Metadata-Driven Model](#metadata-driven-model)
- [Logical Architecture Layers](#logical-architecture-layers)
- [Request Lifecycle](#request-lifecycle)
- [Execution Contexts](#execution-contexts)
- [The AppExchange Ecosystem](#the-appexchange-ecosystem)
- [Org Types and Environments](#org-types-and-environments)
- [Key Architectural Patterns](#key-architectural-patterns)
- [Common Pitfalls](#common-pitfalls)

---

## Overview

Salesforce is a **cloud-based, multi-tenant platform** that provides CRM and enterprise application development capabilities. Unlike traditional application servers where each customer has their own infrastructure, Salesforce runs all customers on shared infrastructure — same servers, same database, same code base — isolated by a metadata-driven architecture.

This design has profound implications for how you build, deploy, and operate on the platform.

## Multi-Tenant Architecture

### How It Works

```
┌──────────────────────────────────────────────────┐
│               Salesforce Infrastructure          │
│                                                  │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐       │
│  │  Org A   │  │  Org B   │  │  Org C   │  ...  │
│  │ (Tenant) │  │ (Tenant) │  │ (Tenant) │       │
│  └──────────┘  └──────────┘  └──────────┘       │
│                                                  │
│  Shared: App Servers, Database, File Storage     │
│  Isolated: Data, Metadata, Configuration         │
│                                                  │
│  ─────────── Governor Limits ───────────────     │
│  (Fair usage enforcement per transaction)        │
└──────────────────────────────────────────────────┘
```

**Key implications:**
- **Governor limits** are not arbitrary restrictions — they prevent any single tenant from monopolizing shared resources
- You cannot modify the underlying database schema directly — you define objects and fields as **metadata**
- All platform upgrades happen simultaneously for all tenants (three releases per year)
- You cannot install custom libraries, change server settings, or manage infrastructure

### Instance Architecture

Each Salesforce org runs on a specific **instance** (e.g., `NA135`, `EU25`, `CS42` for sandboxes). Instances are:
- Geographically distributed data centers
- Independently maintained (you can check status at https://status.salesforce.com/)
- Subject to separate maintenance windows
- Identified by their instance URL (e.g., `https://na135.salesforce.com`)

> **Best Practice:** Never hard-code instance URLs. Use My Domain (`https://yourcompany.my.salesforce.com`) or Named Credentials for integration targets.

## Metadata-Driven Model

Everything in Salesforce is metadata:

| What You Build | How It's Stored | Example |
|---|---|---|
| Custom Objects | Metadata (XML) | `Account_Plan__c.object-meta.xml` |
| Custom Fields | Metadata (XML) | `Revenue__c.field-meta.xml` |
| Apex Classes | Metadata + compiled bytecode | `AccountService.cls-meta.xml` |
| LWC Components | Metadata (JS/HTML/CSS bundle) | `accountList.js-meta.xml` |
| Flows | Metadata (XML) | `Update_Account_Status.flow-meta.xml` |
| Page Layouts | Metadata (XML) | `Account-Account Layout.layout-meta.xml` |
| Permission Sets | Metadata (XML) | `Sales_User.permissionset-meta.xml` |
| Validation Rules | Metadata (embedded in object XML) | Part of the object definition |

### Source Format vs. Metadata API Format

Salesforce has two ways to represent metadata on disk:

**Source Format (SFDX — preferred):**
```
force-app/main/default/
├── objects/
│   └── Account_Plan__c/
│       ├── Account_Plan__c.object-meta.xml
│       └── fields/
│           ├── Status__c.field-meta.xml
│           └── Revenue__c.field-meta.xml
├── classes/
│   ├── AccountService.cls
│   └── AccountService.cls-meta.xml
└── lwc/
    └── accountList/
        ├── accountList.html
        ├── accountList.js
        └── accountList.js-meta.xml
```

**Metadata API Format (legacy):**
```
src/
├── objects/
│   └── Account_Plan__c.object   ← All fields in one file
├── classes/
│   ├── AccountService.cls
│   └── AccountService.cls-meta.xml
└── aura/
    └── accountList/
        └── ...
```

> **Best Practice:** Always use source format with SFDX project structure. It decomposes large metadata files (like object definitions with dozens of fields) into individual files, making version control diffs readable and merge conflicts manageable.

## Logical Architecture Layers

Salesforce follows a three-tier logical architecture:

```
┌─────────────────────────────────────────────┐
│              Presentation Tier              │
│  Lightning Experience, Visualforce, LWC,    │
│  Aura Components, Mobile, Experience Cloud  │
├─────────────────────────────────────────────┤
│             Business Logic Tier             │
│  Apex, Flows, Validation Rules, Formula     │
│  Fields, Workflow Rules, Approval Processes │
├─────────────────────────────────────────────┤
│               Data Tier                     │
│  Standard/Custom Objects, SOQL/SOSL,        │
│  External Objects, Big Objects,             │
│  Platform Events, Change Data Capture       │
└─────────────────────────────────────────────┘
```

### Presentation Tier
- **Lightning Experience (LEX)**: The modern UI framework (replaced Classic in 2015)
- **Lightning Web Components (LWC)**: The preferred component model (since 2019)
- **Aura Components**: Legacy component model (still supported, not recommended for new development)
- **Visualforce**: Server-rendered pages (legacy — use for PDFs, email templates, specific edge cases)
- **Experience Cloud (Communities)**: External-facing portals and sites

### Business Logic Tier
- **Declarative**: Flows, Validation Rules, Formula Fields, Roll-Up Summaries, Approval Processes
- **Programmatic**: Apex triggers, classes, scheduled jobs, batch processes
- **Hybrid**: Invocable Apex called from Flows

### Data Tier
- **Standard Objects**: Account, Contact, Opportunity, Case, Lead, etc.
- **Custom Objects**: Your business entities (`__c` suffix)
- **External Objects**: Virtual objects connected to external data (`__x` suffix)
- **Big Objects**: For billions of records (`__b` suffix)
- **Platform Events**: Pub/sub messaging (`__e` suffix)
- **Custom Metadata Types**: Deployable configuration (`__mdt` suffix)

## Request Lifecycle

When a user or API request hits Salesforce, this is the execution order:

```
1. System Validation Rules (required fields, data types)
2. Before-save Flows (record-triggered, before save)
3. Before Triggers (Apex)
4. System Validation Rules + Custom Validation Rules
5. Duplicate Rules
6. After Triggers (Apex)
7. Assignment Rules
8. Auto-Response Rules
9. After-save Flows (record-triggered, after save)
10. Entitlement Rules
11. Roll-Up Summary Calculations
12. Cross-object formula field updates
13. Criteria-based Sharing Evaluation
14. DML on other records (may restart at step 1 for those records)
15. Post-commit logic (emails sent, platform events published, async Apex enqueued)
```

> **Warning:** This order matters significantly when debugging. A before-trigger change to a field will be visible to validation rules, but a before-save flow change runs *before* the before-trigger. Understanding this sequence is critical for troubleshooting unexpected behavior.

## Execution Contexts

Apex code runs in different execution contexts, each with potentially different governor limits:

| Context | Sync/Async | Key Limits | Use Case |
|---|---|---|---|
| **Trigger** | Synchronous | Standard sync limits | Respond to DML events |
| **Anonymous Block** | Synchronous | Standard sync limits | Developer Console scripts |
| **Visualforce Controller** | Synchronous | Standard sync limits + view state | Page rendering |
| **LWC @AuraEnabled** | Synchronous | Standard sync limits | Component data access |
| **@future** | Asynchronous | Extended async limits | Callouts from triggers, simple async work |
| **Queueable** | Asynchronous | Extended async limits | Chained async processing |
| **Batchable** | Asynchronous | Extended batch limits, 200 record scope | Large data processing |
| **Schedulable** | Asynchronous | Standard sync limits → usually calls Batch | Scheduled jobs |
| **Platform Event Trigger** | Asynchronous | Standard async limits | Event-driven processing |
| **Invocable Method** | Depends on caller | Inherits caller's limits | Called from Flows |

## The AppExchange Ecosystem

The [Salesforce AppExchange](https://appexchange.salesforce.com/) is a marketplace of packaged applications:

- **Managed Packages**: Code and metadata with a namespace prefix; IP protected; can be listed on AppExchange
- **Unlocked Packages**: Modular deployment units; source-tracked; not IP protected
- **Unmanaged Packages**: One-time install; no upgrade path; source code is editable

> **Best Practice:** When evaluating AppExchange packages, check: namespace conflicts, governor limit impact, data model additions, permission requirements, and whether the vendor follows security review standards.

## Org Types and Environments

| Org Type | Purpose | Data | Refresh Cycle |
|---|---|---|---|
| **Production** | Live business operations | Real customer data | N/A |
| **Full Sandbox** | UAT, staging, performance testing | Copy of production data | 29-day interval |
| **Partial Copy Sandbox** | QA, integration testing | Subset via sandbox templates | 5-day interval |
| **Developer Sandbox** | Development and testing | No data (metadata only) | 1-day interval |
| **Developer Pro Sandbox** | Development with more storage | No data (metadata only) | 1-day interval |
| **Scratch Org** | Source-driven development | No data (defined by scratch def) | Up to 30 days |
| **Developer Edition (DE)** | Free, permanent dev org | Sample data only | N/A |
| **Trailhead Playground** | Learning and experimentation | Pre-loaded sample data | N/A |

> **Best Practice:** Use scratch orgs for feature development (source-driven, disposable). Use Developer Sandboxes for long-running development. Use Partial/Full Sandboxes for integration testing and UAT. Always validate deployments in a sandbox before production.

## Key Architectural Patterns

### 1. Separation of Concerns (Apex Enterprise Patterns)

Organize Apex code into layers:

```
┌─────────────────────────────┐
│        API Layer            │  Triggers, REST services, LWC controllers
├─────────────────────────────┤
│      Service Layer          │  Business logic orchestration
├─────────────────────────────┤
│      Domain Layer           │  Object-specific validation & behavior
├─────────────────────────────┤
│      Selector Layer         │  All SOQL queries centralized
├─────────────────────────────┤
│    Unit of Work Layer       │  DML operations centralized
└─────────────────────────────┘
```

### 2. Trigger Handler Pattern

Never put logic directly in trigger files:

```apex
// AccountTrigger.trigger — thin, delegates everything
trigger AccountTrigger on Account (before insert, before update, after insert, after update) {
    AccountTriggerHandler handler = new AccountTriggerHandler();
    handler.run();
}
```

### 3. Async Chain Pattern

For complex multi-step processing:
```
Trigger → Queueable Step 1 → Queueable Step 2 → Send Notification
```

### 4. Platform Event Decoupling

Decouple publishers from subscribers:
```
Sales Process → Publish Order_Placed__e → Inventory Subscriber
                                        → Billing Subscriber  
                                        → Notification Subscriber
```

## Common Pitfalls

| Pitfall | Impact | Prevention |
|---|---|---|
| Hard-coding org-specific IDs | Breaks in sandboxes and other orgs | Use Custom Metadata or queries |
| Ignoring order of execution | Unexpected behavior, double-firing | Study the save order; use one automation tool per object where possible |
| Not planning for bulk | Works in UI, fails in Data Loader | Always test with 200+ records |
| Over-architecture for day one | Technical debt from unused abstractions | Build for today's requirements; refactor when needed |
| Treating Salesforce like a traditional app server | Fighting the platform | Embrace metadata-driven patterns and declarative tools |

---

## Further Reading

- [Salesforce Architects: Well-Architected Framework](https://architect.salesforce.com/well-architected/overview)
- [Salesforce Developer Documentation Home](https://developer.salesforce.com/docs)
- [Trailhead: Platform Development Basics](https://trailhead.salesforce.com/content/learn/modules/platform_dev_basics)
- [Salesforce Multi-Tenant Architecture White Paper](https://developer.salesforce.com/page/Multi_Tenant_Architecture)
