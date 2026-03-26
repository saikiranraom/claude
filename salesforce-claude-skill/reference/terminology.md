# Salesforce Terminology

A glossary of key Salesforce terms, abbreviations, and concepts.

---

## Core Platform

| Term | Definition |
|---|---|
| **Org** | A single Salesforce instance (organization). Each org has its own data, configuration, and customization. |
| **Multi-tenant** | Architecture where all orgs share the same infrastructure and code base, isolated by governor limits and data partitioning. |
| **Metadata** | The structure of your org — objects, fields, classes, flows, page layouts. Everything that defines how the org behaves, as distinct from data. |
| **Metadata API** | The API used to retrieve, deploy, create, update, or delete metadata. |
| **AppExchange** | Salesforce's marketplace for third-party apps and components. |
| **Lightning Platform** | The application development platform underlying Salesforce (formerly Force.com). |
| **Salesforce DX (SFDX)** | A set of developer tools and practices focused on source-driven development, scratch orgs, and CLI workflows. |
| **Salesforce CLI (sf)** | The command-line tool for interacting with Salesforce orgs, deploying metadata, running tests, and more. |

## Data Model

| Term | Definition |
|---|---|
| **SObject** | Any Salesforce object — standard (Account, Contact) or custom (My_Object__c). "SObject" is the Apex base type. |
| **Standard Object** | Built-in objects provided by Salesforce: Account, Contact, Opportunity, Case, Lead, etc. |
| **Custom Object** | User-defined objects with API names ending in `__c`. |
| **External Object** | Objects representing data stored outside Salesforce, accessed via Salesforce Connect. API names end in `__x`. |
| **Custom Metadata Type (CMT)** | Metadata records (not data records) that can be deployed and packaged. API names end in `__mdt`. |
| **Custom Setting** | Org, profile, or user-level configuration data. Hierarchy or List types. |
| **Big Object** | Objects designed for storing billions of records with limited query capabilities. API names end in `__b`. |
| **Platform Event** | Event-based messaging objects for real-time integrations. API names end in `__e`. |
| **Field** | A column on an object. Custom fields end in `__c`. |
| **Record Type** | Allows different page layouts, picklist values, and business processes for the same object. |
| **Lookup Relationship** | A loose reference between two objects. No cascade delete by default. |
| **Master-Detail Relationship** | A tight parent-child relationship. Child inherits sharing, parent can have roll-up summaries, cascade delete. |
| **Junction Object** | A custom object with two master-detail relationships, creating a many-to-many relationship. |
| **External ID** | A field marked as an external identifier, used for upserts and data integration. |
| **Formula Field** | A read-only calculated field. Can reference fields across relationships. |
| **Roll-Up Summary** | An aggregate field (SUM, COUNT, MIN, MAX) on a master object that summarizes child records. |

## Security

| Term | Definition |
|---|---|
| **Profile** | Baseline permissions and settings assigned to a user. Every user has exactly one profile. |
| **Permission Set** | A collection of permissions that can be assigned to users on top of their profile. |
| **Permission Set Group** | A bundle of permission sets assigned as a unit. |
| **Muting Permission Set** | Used within a Permission Set Group to revoke specific permissions. |
| **OWD (Organization-Wide Default)** | The baseline sharing level for each object: Private, Public Read Only, Public Read/Write. |
| **Role Hierarchy** | A tree structure that grants upward visibility — users can see records owned by those below them. |
| **Sharing Rules** | Rules that extend access beyond OWD based on criteria or ownership. |
| **Manual Sharing** | Record-level sharing granted by the record owner or admin. |
| **with sharing** | Apex keyword that enforces the running user's sharing rules. |
| **without sharing** | Apex keyword that bypasses sharing rules (runs in system context). |
| **FLS (Field-Level Security)** | Controls which fields a user can see and edit, per profile/permission set. |
| **CRUD** | Create, Read, Update, Delete — object-level permissions. |

## Development

| Term | Definition |
|---|---|
| **Apex** | Salesforce's proprietary, strongly-typed programming language (Java-like). Runs on the Lightning Platform. |
| **LWC (Lightning Web Components)** | Modern web component framework for building Salesforce UI, based on web standards. |
| **Aura Components** | Legacy component framework, predecessor to LWC. |
| **Visualforce** | Legacy server-rendered page framework using tag-based markup. |
| **SOQL** | Salesforce Object Query Language — SQL-like query language for Salesforce data. |
| **SOSL** | Salesforce Object Search Language — text-based search across multiple objects. |
| **Trigger** | Apex code that executes before or after DML operations on an SObject. |
| **Governor Limits** | Per-transaction resource limits that enforce fair use in a multi-tenant environment. |
| **Bulkification** | Writing code that handles collections (Lists) instead of single records, to respect governor limits. |
| **DML** | Data Manipulation Language — insert, update, upsert, delete, undelete, merge operations. |
| **Wire Service** | LWC mechanism for declaratively fetching data from Apex methods or UI API. |
| **@AuraEnabled** | Annotation that exposes an Apex method to LWC and Aura components. |
| **@InvocableMethod** | Annotation that exposes an Apex method to Flows and Process Builder. |
| **@future** | Annotation for asynchronous Apex methods that run in a separate transaction. |
| **Queueable** | Interface for asynchronous Apex that supports complex types and chaining. |
| **Batch Apex** | Framework for processing large data volumes in chunks (Database.Batchable). |
| **Schedulable** | Interface for scheduling Apex to run at specified times (cron expression). |

## Automation

| Term | Definition |
|---|---|
| **Flow** | Declarative automation tool — can be screen-based (interactive) or auto-launched (background). |
| **Record-Triggered Flow** | A Flow that runs when a record is created, updated, or deleted. |
| **Screen Flow** | A Flow with user-facing screens for guided interactions. |
| **Subflow** | A Flow called from within another Flow. |
| **Approval Process** | A multi-step process for records requiring approval before proceeding. |
| **Assignment Rules** | Rules that auto-assign Leads or Cases to users/queues based on criteria. |
| **Escalation Rules** | Rules that escalate Cases after a specified time period. |
| **Validation Rule** | A formula-based rule that prevents saving a record if the condition is true. |

## Deployment

| Term | Definition |
|---|---|
| **Scratch Org** | A temporary, disposable Salesforce org for development and testing. Created from a Dev Hub. |
| **Dev Hub** | A production org enabled to create and manage scratch orgs. |
| **Sandbox** | A copy of a production org for development, testing, or staging. |
| **Change Set** | A point-and-click tool for deploying metadata between related orgs (e.g., sandbox to production). |
| **Package** | A container for distributing Salesforce metadata. Types: Managed, Unlocked, 2GP. |
| **Source Tracking** | Automatic tracking of metadata changes between a local project and a scratch org/sandbox. |
| **Manifest (package.xml)** | An XML file that specifies which metadata components to deploy or retrieve. |

## APIs

| Term | Definition |
|---|---|
| **REST API** | JSON/XML-based API for CRUD operations and queries. |
| **SOAP API** | XML-based API with enterprise/partner WSDLs. |
| **Bulk API** | REST-based API optimized for large data operations (CSV/JSON). |
| **Streaming API** | Push-based API for real-time notifications (PushTopic, CDC, Platform Events). |
| **Tooling API** | API for developer tools — compile code, run tests, query metadata. |
| **Composite API** | API for executing multiple operations in a single request with dependency support. |
| **Named Credential** | A secure, declarative way to store callout endpoint URLs and authentication credentials. |
| **Connected App** | An application-level OAuth configuration for API authentication. |

## Abbreviations

| Abbreviation | Full Form |
|---|---|
| **SF / SFDC** | Salesforce |
| **LWC** | Lightning Web Components |
| **VF** | Visualforce |
| **SOQL** | Salesforce Object Query Language |
| **SOSL** | Salesforce Object Search Language |
| **DML** | Data Manipulation Language |
| **FLS** | Field-Level Security |
| **OWD** | Organization-Wide Default |
| **CRUD** | Create, Read, Update, Delete |
| **CMT** | Custom Metadata Type |
| **CDC** | Change Data Capture |
| **PE** | Platform Event |
| **2GP** | Second-Generation Packaging |
| **ISV** | Independent Software Vendor |
| **LMA** | License Management App |
| **SFDX** | Salesforce Developer Experience |
| **CI/CD** | Continuous Integration / Continuous Deployment |
| **UAT** | User Acceptance Testing |
