# Lightning Web Components (LWC) Fundamentals

## Table of Contents
- [Overview](#overview)
- [Component Structure](#component-structure)
- [Templates and Data Binding](#templates-and-data-binding)
- [Reactive Properties](#reactive-properties)
- [Wire Service](#wire-service)
- [Imperative Apex Calls](#imperative-apex-calls)
- [Lifecycle Hooks](#lifecycle-hooks)
- [Component Communication](#component-communication)
- [Navigation](#navigation)
- [Working with Base Components](#working-with-base-components)
- [Configuration (Meta XML)](#configuration-meta-xml)

---

## Overview

**Lightning Web Components (LWC)** is Salesforce's modern UI component framework, built on web standards: ES modules, custom elements, Shadow DOM, and HTML templates. LWC replaced Aura Components as the recommended framework in 2019.

### Key Characteristics
- Built on native web standards (not a proprietary framework)
- Uses Shadow DOM for style encapsulation
- One-way data flow (parent → child via properties, child → parent via events)
- Reactive rendering (template re-renders when tracked properties change)
- Direct access to Salesforce data via wire adapters and Apex

## Component Structure

Every LWC is a folder containing at least a JavaScript file and a metadata XML file:

```
myComponent/
├── myComponent.html        ← Template (optional if no UI)
├── myComponent.js          ← Controller (required)
├── myComponent.js-meta.xml ← Metadata configuration (required)
├── myComponent.css         ← Styles (optional)
└── __tests__/              ← Jest tests (optional)
    └── myComponent.test.js
```

### Naming Rules
- Folder name = component name in **camelCase**: `myComponent`
- In HTML markup, use **kebab-case**: `<c-my-component>`
- Namespace prefix: `c` for custom components, `lightning` for base components

### Minimal Component

**myComponent.js**
```javascript
import { LightningElement } from 'lwc';

export default class MyComponent extends LightningElement {
    greeting = 'World';
}
```

**myComponent.html**
```html
<template>
    <p>Hello, {greeting}!</p>
</template>
```

**myComponent.js-meta.xml**
```xml
<?xml version="1.0" encoding="UTF-8"?>
<LightningComponentBundle xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>60.0</apiVersion>
    <isExposed>true</isExposed>
    <targets>
        <target>lightning__RecordPage</target>
        <target>lightning__AppPage</target>
        <target>lightning__HomePage</target>
    </targets>
</LightningComponentBundle>
```

## Templates and Data Binding

### Property Binding

```html
<template>
    <!-- One-way data binding from JS property -->
    <p>{name}</p>
    <p>{account.Name}</p>
    
    <!-- Computed expressions are NOT supported in templates -->
    <!-- Use getters instead -->
    <p>{fullName}</p>
    
    <!-- Conditional rendering -->
    <template lwc:if={isVisible}>
        <p>This is visible</p>
    </template>
    <template lwc:elseif={isAlternate}>
        <p>Alternate view</p>
    </template>
    <template lwc:else>
        <p>Default view</p>
    </template>
    
    <!-- Iteration -->
    <template for:each={contacts} for:item="contact">
        <p key={contact.Id}>{contact.Name}</p>
    </template>
    
    <!-- Iterator (with first/last flags) -->
    <template iterator:it={contacts}>
        <li key={it.value.Id}>
            <template lwc:if={it.first}>
                <strong>First: </strong>
            </template>
            {it.value.Name}
        </li>
    </template>
</template>
```

### Getters (Computed Properties)

```javascript
export default class MyComponent extends LightningElement {
    firstName = 'Jane';
    lastName = 'Doe';
    
    get fullName() {
        return `${this.firstName} ${this.lastName}`;
    }
    
    get hasRecords() {
        return this.records && this.records.length > 0;
    }
    
    get recordCount() {
        return this.records ? this.records.length : 0;
    }
    
    get statusClass() {
        return this.isActive ? 'slds-text-color_success' : 'slds-text-color_error';
    }
}
```

## Reactive Properties

### Public Properties (`@api`)

Publicly accessible from parent components. Changes trigger re-render.

```javascript
import { LightningElement, api } from 'lwc';

export default class ChildComponent extends LightningElement {
    @api recordId;        // Set by parent or runtime
    @api objectApiName;   // Set by parent or runtime
    
    // Public method callable by parent
    @api
    validate() {
        // Custom validation logic
        return { isValid: true };
    }
    
    // Setter/getter for complex logic on property change
    _status;
    @api
    get status() {
        return this._status;
    }
    set status(value) {
        this._status = value;
        this.processStatusChange();
    }
}
```

### Private Reactive Properties

Since LWC v1.9.0, all primitive and object properties are reactive by default. The `@track` decorator is only needed to track deep changes in objects/arrays.

```javascript
export default class MyComponent extends LightningElement {
    // Reactive by default (primitives)
    count = 0;
    name = '';
    isLoading = false;
    
    // For deep object tracking, reassign the object
    account = { Name: 'Acme', Industry: 'Tech' };
    
    updateAccount() {
        // ✅ Creates new object reference — triggers re-render
        this.account = { ...this.account, Industry: 'Finance' };
        
        // ❌ Mutating same reference — does NOT trigger re-render
        // this.account.Industry = 'Finance';
    }
    
    // Same for arrays
    items = [];
    
    addItem(item) {
        // ✅ New array reference
        this.items = [...this.items, item];
        
        // ❌ Mutation — does NOT trigger re-render
        // this.items.push(item);
    }
}
```

## Wire Service

The wire service provides a **declarative, reactive** way to read Salesforce data.

### Wire to a Property

```javascript
import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import NAME_FIELD from '@salesforce/schema/Account.Name';
import INDUSTRY_FIELD from '@salesforce/schema/Account.Industry';

export default class AccountDetail extends LightningElement {
    @api recordId;
    
    @wire(getRecord, { recordId: '$recordId', fields: [NAME_FIELD, INDUSTRY_FIELD] })
    account;
    
    get accountName() {
        return getFieldValue(this.account.data, NAME_FIELD);
    }
    
    get accountIndustry() {
        return getFieldValue(this.account.data, INDUSTRY_FIELD);
    }
    
    get hasError() {
        return this.account.error;
    }
}
```

### Wire to a Function

```javascript
@wire(getRecord, { recordId: '$recordId', fields: [NAME_FIELD] })
wiredAccount({ error, data }) {
    if (data) {
        this.accountName = getFieldValue(data, NAME_FIELD);
        this.error = undefined;
    } else if (error) {
        this.error = error;
        this.accountName = undefined;
    }
}
```

### Wire with Apex Methods

```javascript
import { LightningElement, wire } from 'lwc';
import getAccounts from '@salesforce/apex/AccountController.getAccounts';

export default class AccountList extends LightningElement {
    @wire(getAccounts)
    accounts;
    
    get hasAccounts() {
        return this.accounts.data && this.accounts.data.length > 0;
    }
}
```

**Apex controller:**
```apex
public with sharing class AccountController {
    
    @AuraEnabled(cacheable=true)
    public static List<Account> getAccounts() {
        return [SELECT Id, Name, Industry FROM Account 
                WITH SECURITY_ENFORCED 
                ORDER BY Name 
                LIMIT 50];
    }
}
```

> **Warning:** `@AuraEnabled(cacheable=true)` methods are **read-only** — they cannot perform DML. The cache is client-side and is automatically refreshed. Use `refreshApex()` to force a refresh.

### Refreshing Wire Data

```javascript
import { refreshApex } from '@salesforce/apex';

export default class AccountList extends LightningElement {
    wiredAccountsResult;
    accounts;
    
    @wire(getAccounts)
    wiredAccounts(result) {
        this.wiredAccountsResult = result;
        const { data, error } = result;
        if (data) {
            this.accounts = data;
        }
    }
    
    async handleRefresh() {
        await refreshApex(this.wiredAccountsResult);
    }
}
```

## Imperative Apex Calls

For non-cacheable operations (creates, updates, deletes):

```javascript
import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createAccount from '@salesforce/apex/AccountController.createAccount';

export default class AccountCreator extends LightningElement {
    accountName = '';
    isLoading = false;
    
    handleNameChange(event) {
        this.accountName = event.target.value;
    }
    
    async handleCreate() {
        if (!this.accountName) return;
        
        this.isLoading = true;
        try {
            const result = await createAccount({ name: this.accountName });
            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message: `Account created: ${result.Name}`,
                variant: 'success'
            }));
            this.accountName = '';
        } catch (error) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: error.body?.message || 'An error occurred',
                variant: 'error'
            }));
        } finally {
            this.isLoading = false;
        }
    }
}
```

**Apex controller:**
```apex
public with sharing class AccountController {
    
    @AuraEnabled
    public static Account createAccount(String name) {
        Account acc = new Account(Name = name);
        SObjectAccessDecision decision = Security.stripInaccessible(
            AccessType.CREATABLE, new List<Account>{ acc }
        );
        insert decision.getRecords();
        return (Account) decision.getRecords()[0];
    }
}
```

## Lifecycle Hooks

```javascript
export default class LifecycleDemo extends LightningElement {
    
    // 1. Called when component is created (before DOM)
    constructor() {
        super(); // Required
        // Do NOT access DOM here
        // Do NOT set properties that trigger wire calls
        console.log('constructor');
    }
    
    // 2. Called when component is inserted into DOM
    connectedCallback() {
        console.log('connectedCallback');
        // Good for: event listeners, initial data fetching, subscriptions
        // DOM is available but child components may not be rendered yet
    }
    
    // 3. Called after every render (initial + re-renders)
    renderedCallback() {
        console.log('renderedCallback');
        // Good for: DOM manipulation after rendering
        // WARNING: Avoid changing tracked properties here (infinite loop risk)
        // Use a flag to run logic only once:
        if (!this.hasRendered) {
            this.hasRendered = true;
            // One-time DOM setup
        }
    }
    
    // 4. Called when component is removed from DOM
    disconnectedCallback() {
        console.log('disconnectedCallback');
        // Good for: cleanup — remove event listeners, unsubscribe
    }
    
    // 5. Called when a child component throws an error
    errorCallback(error, stack) {
        console.error('Error in child:', error.message);
        console.error('Stack:', stack);
        // Good for: error boundaries — display fallback UI
    }
}
```

## Component Communication

### Parent → Child (Properties and Public Methods)

**Parent:**
```html
<template>
    <c-child-component
        name={accountName}
        record-id={recordId}
        onselect={handleSelect}>
    </c-child-component>
</template>
```

**Child:**
```javascript
export default class ChildComponent extends LightningElement {
    @api name;
    @api recordId;
    
    @api
    focus() {
        this.template.querySelector('input')?.focus();
    }
}
```

### Child → Parent (Custom Events)

**Child (dispatches event):**
```javascript
handleClick() {
    const event = new CustomEvent('select', {
        detail: { 
            recordId: this.recordId,
            name: this.name 
        }
    });
    this.dispatchEvent(event);
}
```

**Parent (handles event):**
```html
<c-child-component onselect={handleSelect}></c-child-component>
```
```javascript
handleSelect(event) {
    const { recordId, name } = event.detail;
    console.log(`Selected: ${name} (${recordId})`);
}
```

### Unrelated Components (Lightning Message Service)

**Message Channel:** `myMessageChannel.messageChannel-meta.xml`
```xml
<?xml version="1.0" encoding="UTF-8"?>
<LightningMessageChannel xmlns="http://soap.sforce.com/2006/04/metadata">
    <masterLabel>MyMessageChannel</masterLabel>
    <isExposed>true</isExposed>
    <messageFields>
        <fieldName>recordId</fieldName>
        <description>The record ID</description>
    </messageFields>
    <messageFields>
        <fieldName>source</fieldName>
        <description>Source component name</description>
    </messageFields>
</LightningMessageChannel>
```

**Publisher:**
```javascript
import { publish, MessageContext } from 'lightning/messageService';
import MY_CHANNEL from '@salesforce/messageChannel/myMessageChannel__c';

export default class Publisher extends LightningElement {
    @wire(MessageContext)
    messageContext;
    
    handlePublish() {
        publish(this.messageContext, MY_CHANNEL, {
            recordId: this.selectedId,
            source: 'publisher-component'
        });
    }
}
```

**Subscriber:**
```javascript
import { subscribe, unsubscribe, MessageContext } from 'lightning/messageService';
import MY_CHANNEL from '@salesforce/messageChannel/myMessageChannel__c';

export default class Subscriber extends LightningElement {
    subscription = null;
    
    @wire(MessageContext)
    messageContext;
    
    connectedCallback() {
        this.subscription = subscribe(
            this.messageContext,
            MY_CHANNEL,
            (message) => this.handleMessage(message)
        );
    }
    
    disconnectedCallback() {
        unsubscribe(this.subscription);
        this.subscription = null;
    }
    
    handleMessage(message) {
        this.recordId = message.recordId;
    }
}
```

## Navigation

```javascript
import { NavigationMixin } from 'lightning/navigation';

export default class NavigationDemo extends NavigationMixin(LightningElement) {
    
    // Navigate to a record page
    navigateToRecord(recordId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: 'Account',
                actionName: 'view'
            }
        });
    }
    
    // Navigate to a list view
    navigateToListView() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Account',
                actionName: 'list'
            }
        });
    }
    
    // Navigate to a custom tab / Lightning page
    navigateToTab() {
        this[NavigationMixin.Navigate]({
            type: 'standard__navItemPage',
            attributes: {
                apiName: 'My_Custom_Tab'
            }
        });
    }
    
    // Generate a URL (without navigating)
    async getRecordUrl(recordId) {
        const url = await this[NavigationMixin.GenerateUrl]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                actionName: 'view'
            }
        });
        return url;
    }
}
```

## Working with Base Components

### lightning-record-form (Easiest CRUD)

```html
<template>
    <lightning-record-form
        record-id={recordId}
        object-api-name="Account"
        fields={fields}
        mode="edit"
        onsuccess={handleSuccess}>
    </lightning-record-form>
</template>
```
```javascript
import NAME from '@salesforce/schema/Account.Name';
import INDUSTRY from '@salesforce/schema/Account.Industry';

export default class AccountForm extends LightningElement {
    @api recordId;
    fields = [NAME, INDUSTRY];
    
    handleSuccess(event) {
        const id = event.detail.id;
        // Show toast, navigate, etc.
    }
}
```

### lightning-datatable

```html
<template>
    <lightning-datatable
        key-field="Id"
        data={accounts}
        columns={columns}
        sorted-by={sortedBy}
        sorted-direction={sortedDirection}
        onsort={handleSort}
        onrowaction={handleRowAction}>
    </lightning-datatable>
</template>
```
```javascript
const COLUMNS = [
    { label: 'Name', fieldName: 'Name', type: 'text', sortable: true },
    { label: 'Industry', fieldName: 'Industry', type: 'text' },
    { label: 'Revenue', fieldName: 'AnnualRevenue', type: 'currency' },
    {
        type: 'action',
        typeAttributes: {
            rowActions: [
                { label: 'Edit', name: 'edit' },
                { label: 'Delete', name: 'delete' }
            ]
        }
    }
];

export default class AccountTable extends LightningElement {
    columns = COLUMNS;
    accounts;
    
    @wire(getAccounts)
    wiredAccounts({ data, error }) {
        if (data) this.accounts = data;
    }
    
    handleRowAction(event) {
        const action = event.detail.action;
        const row = event.detail.row;
        switch (action.name) {
            case 'edit':
                this.navigateToRecord(row.Id);
                break;
            case 'delete':
                this.deleteAccount(row.Id);
                break;
        }
    }
}
```

## Configuration (Meta XML)

### Target Configurability

```xml
<?xml version="1.0" encoding="UTF-8"?>
<LightningComponentBundle xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>60.0</apiVersion>
    <isExposed>true</isExposed>
    <masterLabel>Account Summary</masterLabel>
    <description>Displays account summary information</description>
    
    <targets>
        <target>lightning__RecordPage</target>
        <target>lightning__AppPage</target>
        <target>lightning__HomePage</target>
        <target>lightning__FlowScreen</target>
        <target>lightningCommunity__Page</target>
    </targets>
    
    <targetConfigs>
        <targetConfig targets="lightning__RecordPage">
            <objects>
                <object>Account</object>
                <object>Contact</object>
            </objects>
            <property name="showRevenue" type="Boolean" default="true"
                      label="Show Revenue" description="Toggle revenue display" />
            <property name="maxRecords" type="Integer" default="10"
                      label="Max Records" description="Maximum records to display" />
        </targetConfig>
        
        <targetConfig targets="lightning__FlowScreen">
            <property name="inputRecordId" type="String" role="inputOnly"
                      label="Record ID" description="The record to display" />
            <property name="outputStatus" type="String" role="outputOnly"
                      label="Status" description="Processing status" />
        </targetConfig>
    </targetConfigs>
</LightningComponentBundle>
```

### Available Targets

| Target | Where the Component Appears |
|---|---|
| `lightning__RecordPage` | Record detail pages (via Lightning App Builder) |
| `lightning__AppPage` | Custom app pages |
| `lightning__HomePage` | Home page |
| `lightning__FlowScreen` | Screen Flows |
| `lightning__UtilityBar` | Utility bar |
| `lightning__Tab` | Custom tab |
| `lightningCommunity__Page` | Experience Cloud pages |
| `lightningCommunity__Default` | Experience Cloud with default properties |
| `lightning__Inbox` | Outlook/Gmail integration |
| `lightningSnapin__ChatMessage` | Embedded Service chat |

---

## Further Reading

- [LWC Developer Guide](https://developer.salesforce.com/docs/platform/lwc/guide)
- [LWC Component Reference](https://developer.salesforce.com/docs/component-library/overview/components)
- [LWC Recipes (GitHub)](https://github.com/trailheadapps/lwc-recipes)
- [Trailhead: Lightning Web Components Basics](https://trailhead.salesforce.com/content/learn/modules/lightning-web-components-basics)
