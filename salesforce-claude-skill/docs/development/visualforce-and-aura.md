# Visualforce and Aura Components

## Table of Contents
- [Visualforce Overview](#visualforce-overview)
- [Visualforce Page Structure](#visualforce-page-structure)
- [Standard Controllers](#standard-controllers)
- [Custom Controllers and Extensions](#custom-controllers-and-extensions)
- [Visualforce Patterns](#visualforce-patterns)
- [Aura Components Overview](#aura-components-overview)
- [Aura Component Structure](#aura-component-structure)
- [Aura Events](#aura-events)
- [Aura Best Practices](#aura-best-practices)
- [Migration to LWC](#migration-to-lwc)

---

## Visualforce Overview

Visualforce is Salesforce's legacy page-based UI framework. It uses a tag-based markup language with server-side controller logic. **For new development, prefer LWC.** Visualforce remains relevant for:

- Overriding standard page layouts
- Rendering PDFs (`renderAs="pdf"`)
- Email templates
- Legacy customizations that haven't been migrated
- Custom login/authentication pages

## Visualforce Page Structure

### Basic Page

```xml
<apex:page standardController="Account" lightningStylesheets="true">
    <apex:pageBlock title="Account Details">
        <apex:pageBlockSection columns="2">
            <apex:outputField value="{!Account.Name}" />
            <apex:outputField value="{!Account.Industry}" />
            <apex:outputField value="{!Account.Phone}" />
            <apex:outputField value="{!Account.Website}" />
        </apex:pageBlockSection>
    </apex:pageBlock>
    
    <apex:pageBlock title="Related Contacts">
        <apex:pageBlockTable value="{!Account.Contacts}" var="con">
            <apex:column value="{!con.Name}" />
            <apex:column value="{!con.Email}" />
            <apex:column value="{!con.Phone}" />
        </apex:pageBlockTable>
    </apex:pageBlock>
</apex:page>
```

### Editable Form

```xml
<apex:page standardController="Account">
    <apex:form>
        <apex:pageBlock title="Edit Account" mode="edit">
            <apex:pageBlockButtons>
                <apex:commandButton action="{!save}" value="Save" />
                <apex:commandButton action="{!cancel}" value="Cancel" />
            </apex:pageBlockButtons>
            <apex:pageBlockSection title="Account Information" columns="2">
                <apex:inputField value="{!Account.Name}" required="true" />
                <apex:inputField value="{!Account.Industry}" />
                <apex:inputField value="{!Account.Phone}" />
                <apex:inputField value="{!Account.Website}" />
            </apex:pageBlockSection>
        </apex:pageBlock>
    </apex:form>
</apex:page>
```

## Standard Controllers

Every standard and custom object has a built-in standard controller:

```xml
<!-- Single record controller -->
<apex:page standardController="Account">
    <h1>{!Account.Name}</h1>
</apex:page>

<!-- List controller (pagination) -->
<apex:page standardController="Account" recordSetVar="accounts">
    <apex:pageBlock>
        <apex:pageBlockTable value="{!accounts}" var="acc">
            <apex:column value="{!acc.Name}" />
            <apex:column value="{!acc.Industry}" />
        </apex:pageBlockTable>
        <apex:panelGrid columns="2">
            <apex:commandLink action="{!previous}" value="Previous" 
                              rendered="{!hasPrevious}" />
            <apex:commandLink action="{!next}" value="Next" 
                              rendered="{!hasNext}" />
        </apex:panelGrid>
    </apex:pageBlock>
</apex:page>
```

## Custom Controllers and Extensions

### Custom Controller

```apex
public with sharing class AccountSearchController {
    
    public String searchTerm { get; set; }
    public List<Account> results { get; private set; }
    
    public AccountSearchController() {
        results = new List<Account>();
    }
    
    public PageReference search() {
        if (String.isBlank(searchTerm)) {
            ApexPages.addMessage(new ApexPages.Message(
                ApexPages.Severity.WARNING, 'Please enter a search term'));
            return null;
        }
        
        String safeTerm = '%' + String.escapeSingleQuotes(searchTerm) + '%';
        results = [
            SELECT Id, Name, Industry, Phone
            FROM Account
            WHERE Name LIKE :safeTerm
            WITH SECURITY_ENFORCED
            LIMIT 50
        ];
        
        if (results.isEmpty()) {
            ApexPages.addMessage(new ApexPages.Message(
                ApexPages.Severity.INFO, 'No results found'));
        }
        
        return null; // Stay on same page
    }
}
```

```xml
<apex:page controller="AccountSearchController" lightningStylesheets="true">
    <apex:form>
        <apex:pageMessages />
        <apex:pageBlock title="Account Search">
            <apex:pageBlockSection>
                <apex:inputText value="{!searchTerm}" label="Search" />
                <apex:commandButton action="{!search}" value="Search" reRender="results" />
            </apex:pageBlockSection>
        </apex:pageBlock>
        
        <apex:pageBlock title="Results" id="results">
            <apex:pageBlockTable value="{!results}" var="acc" 
                                 rendered="{!results.size > 0}">
                <apex:column headerValue="Name">
                    <apex:outputLink value="/{!acc.Id}">{!acc.Name}</apex:outputLink>
                </apex:column>
                <apex:column value="{!acc.Industry}" />
                <apex:column value="{!acc.Phone}" />
            </apex:pageBlockTable>
        </apex:pageBlock>
    </apex:form>
</apex:page>
```

### Controller Extension

Extensions add functionality to standard controllers:

```apex
public with sharing class AccountExtension {
    
    private final Account account;
    private ApexPages.StandardController stdController;
    
    public AccountExtension(ApexPages.StandardController stdController) {
        this.stdController = stdController;
        this.account = (Account) stdController.getRecord();
    }
    
    public List<Case> getOpenCases() {
        return [
            SELECT Id, CaseNumber, Subject, Status, CreatedDate
            FROM Case
            WHERE AccountId = :account.Id AND IsClosed = false
            WITH SECURITY_ENFORCED
            ORDER BY CreatedDate DESC
            LIMIT 20
        ];
    }
    
    public PageReference saveAndRedirect() {
        try {
            stdController.save();
            return new PageReference('/' + account.Id);
        } catch (DmlException e) {
            ApexPages.addMessages(e);
            return null;
        }
    }
}
```

```xml
<apex:page standardController="Account" extensions="AccountExtension">
    <apex:pageBlock title="{!Account.Name}">
        <apex:pageBlockSection title="Open Cases">
            <apex:pageBlockTable value="{!openCases}" var="c">
                <apex:column value="{!c.CaseNumber}" />
                <apex:column value="{!c.Subject}" />
                <apex:column value="{!c.Status}" />
            </apex:pageBlockTable>
        </apex:pageBlockSection>
    </apex:pageBlock>
</apex:page>
```

## Visualforce Patterns

### Render as PDF

```xml
<apex:page standardController="Quote__c" extensions="QuotePdfExtension"
           renderAs="pdf" applyBodyTag="false" showHeader="false">
    <html>
    <head>
        <style>
            body { font-family: Arial, sans-serif; font-size: 12px; }
            .header { text-align: center; margin-bottom: 20px; }
            table { width: 100%; border-collapse: collapse; }
            th, td { border: 1px solid #ccc; padding: 8px; text-align: left; }
            th { background-color: #f0f0f0; }
            .total { font-weight: bold; text-align: right; }
        </style>
    </head>
    <body>
        <div class="header">
            <h1>Quote #{!Quote__c.Name}</h1>
            <p>Date: <apex:outputText value="{0,date,MMMM d, yyyy}">
                <apex:param value="{!Quote__c.CreatedDate}" />
            </apex:outputText></p>
        </div>
        
        <table>
            <tr>
                <th>Product</th>
                <th>Quantity</th>
                <th>Unit Price</th>
                <th>Total</th>
            </tr>
            <apex:repeat value="{!lineItems}" var="item">
                <tr>
                    <td>{!item.Product__r.Name}</td>
                    <td>{!item.Quantity__c}</td>
                    <td>
                        <apex:outputText value="{0,number,$#,##0.00}">
                            <apex:param value="{!item.UnitPrice__c}" />
                        </apex:outputText>
                    </td>
                    <td>
                        <apex:outputText value="{0,number,$#,##0.00}">
                            <apex:param value="{!item.TotalPrice__c}" />
                        </apex:outputText>
                    </td>
                </tr>
            </apex:repeat>
        </table>
        
        <p class="total">Grand Total: 
            <apex:outputText value="{0,number,$#,##0.00}">
                <apex:param value="{!Quote__c.Total_Amount__c}" />
            </apex:outputText>
        </p>
    </body>
    </html>
</apex:page>
```

### Action Functions (Ajax)

```xml
<apex:page controller="DashboardController">
    <apex:form>
        <apex:actionFunction name="loadData" action="{!loadRegionData}"
                            reRender="dataPanel" status="loading">
            <apex:param name="region" assignTo="{!selectedRegion}" value="" />
        </apex:actionFunction>
        
        <apex:actionStatus id="loading">
            <apex:facet name="start">Loading...</apex:facet>
        </apex:actionStatus>
        
        <select onchange="loadData(this.value)">
            <option value="">Select Region</option>
            <option value="West">West</option>
            <option value="East">East</option>
        </select>
        
        <apex:outputPanel id="dataPanel">
            <apex:pageBlockTable value="{!regionData}" var="d">
                <apex:column value="{!d.Name}" />
                <apex:column value="{!d.Revenue__c}" />
            </apex:pageBlockTable>
        </apex:outputPanel>
    </apex:form>
</apex:page>
```

---

## Aura Components Overview

Aura is the predecessor to LWC. It uses a component-based model with a client-side controller pattern. **For new development, prefer LWC.** Aura remains relevant for:

- Lightning Out (embedding in external sites)
- Quick actions that require event handling not yet supported in LWC
- Wrapping LWC components when Aura-only features are needed
- Existing components not yet migrated

## Aura Component Structure

An Aura component consists of multiple files in a bundle:

```
myComponent/
├── myComponent.cmp          <!-- Markup -->
├── myComponentController.js <!-- Client-side controller -->
├── myComponentHelper.js     <!-- Reusable helper functions -->
├── myComponent.css          <!-- Styles -->
├── myComponent.design       <!-- App Builder properties -->
├── myComponent.svg          <!-- Icon -->
└── myComponent.auradoc      <!-- Documentation -->
```

### Component Markup (`.cmp`)

```xml
<aura:component implements="flexipage:availableForRecordHome,force:hasRecordId"
                access="global"
                controller="AccountController">
    
    <!-- Attributes -->
    <aura:attribute name="recordId" type="Id" />
    <aura:attribute name="account" type="Account" />
    <aura:attribute name="contacts" type="Contact[]" default="[]" />
    <aura:attribute name="isLoading" type="Boolean" default="true" />
    
    <!-- Event Handlers -->
    <aura:handler name="init" value="{!this}" action="{!c.doInit}" />
    <aura:handler event="force:refreshView" action="{!c.handleRefresh}" />
    
    <!-- UI -->
    <lightning:card title="{!v.account.Name}" iconName="standard:account">
        <aura:if isTrue="{!v.isLoading}">
            <lightning:spinner alternativeText="Loading" size="small" />
            
            <aura:set attribute="else">
                <aura:iteration items="{!v.contacts}" var="con">
                    <p>
                        <lightning:formattedName 
                            firstName="{!con.FirstName}"
                            lastName="{!con.LastName}" />
                        — {!con.Email}
                    </p>
                </aura:iteration>
            </aura:set>
        </aura:if>
        
        <aura:set attribute="actions">
            <lightning:button label="Refresh" onclick="{!c.handleRefresh}" />
        </aura:set>
    </lightning:card>
</aura:component>
```

### Controller (`Controller.js`)

```javascript
({
    doInit : function(component, event, helper) {
        helper.loadAccountData(component);
    },
    
    handleRefresh : function(component, event, helper) {
        component.set('v.isLoading', true);
        helper.loadAccountData(component);
    }
})
```

### Helper (`Helper.js`)

```javascript
({
    loadAccountData : function(component) {
        var action = component.get('c.getAccountWithContacts');
        action.setParams({
            accountId: component.get('v.recordId')
        });
        
        action.setCallback(this, function(response) {
            var state = response.getState();
            
            if (state === 'SUCCESS') {
                var result = response.getReturnValue();
                component.set('v.account', result.account);
                component.set('v.contacts', result.contacts);
            } else if (state === 'ERROR') {
                this.showToast(component, 'Error', 
                    this.getErrors(response), 'error');
            }
            
            component.set('v.isLoading', false);
        });
        
        $A.enqueueAction(action);
    },
    
    getErrors : function(response) {
        var errors = response.getError();
        if (errors && errors.length > 0) {
            return errors[0].message;
        }
        return 'Unknown error';
    },
    
    showToast : function(component, title, message, type) {
        var toastEvent = $A.get('e.force:showToast');
        toastEvent.setParams({
            title: title,
            message: message,
            type: type
        });
        toastEvent.fire();
    }
})
```

## Aura Events

### Component Event (Child → Parent)

```xml
<!-- Event definition: contactSelected.evt -->
<aura:event type="COMPONENT" description="Fired when a contact is selected">
    <aura:attribute name="contactId" type="Id" />
    <aura:attribute name="contactName" type="String" />
</aura:event>
```

```xml
<!-- Child: registers and fires -->
<aura:component>
    <aura:registerEvent name="onContactSelect" type="c:contactSelected" />
    <lightning:button label="Select" onclick="{!c.selectContact}" />
</aura:component>
```

```javascript
// Child controller
({
    selectContact : function(component, event, helper) {
        var evt = component.getEvent('onContactSelect');
        evt.setParams({
            contactId: component.get('v.contact.Id'),
            contactName: component.get('v.contact.Name')
        });
        evt.fire();
    }
})
```

```xml
<!-- Parent: handles -->
<aura:component>
    <c:contactListItem onContactSelect="{!c.handleSelection}" />
</aura:component>
```

### Application Event (Any → Any)

```xml
<!-- Event definition: appNotification.evt -->
<aura:event type="APPLICATION">
    <aura:attribute name="message" type="String" />
    <aura:attribute name="severity" type="String" default="info" />
</aura:event>
```

```javascript
// Fire from anywhere
var appEvent = $A.get('e.c:appNotification');
appEvent.setParams({ message: 'Record updated', severity: 'success' });
appEvent.fire();
```

```xml
<!-- Handle from anywhere -->
<aura:handler event="c:appNotification" action="{!c.handleNotification}" />
```

## Aura Best Practices

| Area | Practice |
|---|---|
| **Logic** | Keep controllers thin, put logic in helpers |
| **Server calls** | Use `action.setStorable()` for cacheable reads |
| **Error handling** | Always check `response.getState()` |
| **Attributes** | Use typed attributes, set sensible defaults |
| **Events** | Prefer component events over application events |
| **Performance** | Minimize server round-trips, batch related calls |
| **Security** | Use `$A.get('e.force:...')` for platform events |

---

## Migration to LWC

When migrating Aura to LWC, follow these mappings:

| Aura Concept | LWC Equivalent |
|---|---|
| `<aura:component>` | Class extends `LightningElement` |
| `<aura:attribute>` | `@api` property |
| `<aura:handler name="init">` | `connectedCallback()` |
| `component.get('v.prop')` | `this.prop` |
| `component.set('v.prop', val)` | `this.prop = val` (with `@track` if needed) |
| `<aura:iteration>` | `<template for:each>` |
| `<aura:if>` | `<template if:true>` / `<template lwc:if>` |
| `$A.enqueueAction(action)` | `@wire` or imperative import |
| Component events | `CustomEvent` + `dispatchEvent()` |
| Application events | Lightning Message Service (LMS) |
| `aura:method` | `@api` method |
| Force events (`e.force:showToast`) | Import from `lightning/platformShowToastEvent` |
| `helper.js` | Private methods on the class |

### Migration Example

**Aura (before):**
```xml
<aura:component controller="MyController">
    <aura:attribute name="recordId" type="Id" />
    <aura:attribute name="name" type="String" />
    <aura:handler name="init" value="{!this}" action="{!c.doInit}" />
    <p>{!v.name}</p>
</aura:component>
```

```javascript
// Controller
({ doInit : function(cmp) {
    var action = cmp.get('c.getName');
    action.setParams({ recordId: cmp.get('v.recordId') });
    action.setCallback(this, function(res) {
        if (res.getState() === 'SUCCESS') {
            cmp.set('v.name', res.getReturnValue());
        }
    });
    $A.enqueueAction(action);
}})
```

**LWC (after):**
```javascript
import { LightningElement, api, wire } from 'lwc';
import getName from '@salesforce/apex/MyController.getName';

export default class MyComponent extends LightningElement {
    @api recordId;
    name;

    @wire(getName, { recordId: '$recordId' })
    wiredName({ data, error }) {
        if (data) {
            this.name = data;
        }
    }
}
```

```html
<template>
    <p>{name}</p>
</template>
```

---

## Further Reading

- [Visualforce Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.pages.meta/pages/)
- [Aura Components Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.lightning.meta/lightning/)
- [Migrate from Aura to LWC](https://developer.salesforce.com/docs/platform/lwc/guide/migrate-introduction.html)
