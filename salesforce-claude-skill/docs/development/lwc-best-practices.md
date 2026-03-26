# LWC Best Practices

## Table of Contents
- [Component Design](#component-design)
- [Performance](#performance)
- [Security](#security)
- [Testing with Jest](#testing-with-jest)
- [SLDS and Styling](#slds-and-styling)
- [Error Handling](#error-handling)
- [Accessibility](#accessibility)
- [Common Anti-Patterns](#common-anti-patterns)

---

## Component Design

### Single Responsibility

Each component should do one thing well. Split complex UIs into smaller, reusable components.

```
accountManager/               ← Container (orchestrates)
├── accountSearch/            ← Search input + filter
├── accountTable/             ← Data display
└── accountDetail/            ← Record detail view
```

### Use Base Components First

Before building custom UI, check if a base Lightning component exists:

| Need | Base Component |
|---|---|
| Record create/edit form | `lightning-record-form`, `lightning-record-edit-form` |
| Record display | `lightning-record-view-form` |
| Data table | `lightning-datatable` |
| Input fields | `lightning-input`, `lightning-combobox`, `lightning-textarea` |
| Cards and layout | `lightning-card`, `lightning-layout` |
| File upload | `lightning-file-upload` |
| Modals | `lightning-modal` (API v55.0+) |

### Property Validation

```javascript
import { LightningElement, api } from 'lwc';

export default class ValidatedComponent extends LightningElement {
    _maxItems;
    
    @api
    get maxItems() {
        return this._maxItems;
    }
    set maxItems(value) {
        const parsed = parseInt(value, 10);
        if (isNaN(parsed) || parsed < 1) {
            this._maxItems = 10; // Default fallback
        } else {
            this._maxItems = Math.min(parsed, 200); // Cap at 200
        }
    }
}
```

## Performance

### Minimize Wire Adapter Calls

```javascript
// ❌ Too many fields in separate wire calls
@wire(getRecord, { recordId: '$recordId', fields: [NAME_FIELD] })
name;

@wire(getRecord, { recordId: '$recordId', fields: [INDUSTRY_FIELD] })
industry;

// ✅ Single wire call with all fields
@wire(getRecord, { recordId: '$recordId', fields: [NAME_FIELD, INDUSTRY_FIELD, REVENUE_FIELD] })
account;
```

### Debounce User Input

```javascript
handleSearch(event) {
    const searchTerm = event.target.value;
    window.clearTimeout(this.delayTimeout);
    this.delayTimeout = setTimeout(() => {
        this.searchKey = searchTerm;
        this.performSearch();
    }, 300); // 300ms debounce
}
```

### Lazy Load Heavy Components

```html
<template>
    <lightning-card title="Dashboard">
        <template lwc:if={showChart}>
            <c-heavy-chart-component data={chartData}></c-heavy-chart-component>
        </template>
        <template lwc:else>
            <lightning-button label="Load Chart" onclick={loadChart}></lightning-button>
        </template>
    </lightning-card>
</template>
```

### Avoid Unnecessary Re-renders

```javascript
// ❌ Creating new objects in getters causes re-render loops
get columns() {
    return [  // New array reference every time!
        { label: 'Name', fieldName: 'Name' }
    ];
}

// ✅ Define as a class-level constant or module-level constant
const COLUMNS = Object.freeze([
    { label: 'Name', fieldName: 'Name', type: 'text' },
    { label: 'Industry', fieldName: 'Industry', type: 'text' }
]);

export default class MyTable extends LightningElement {
    columns = COLUMNS;
}
```

## Security

### Never Trust Client-Side Data

```javascript
// ❌ Client-side authorization check (can be bypassed)
if (this.userProfile === 'System Administrator') {
    this.showDeleteButton = true;
}

// ✅ Server-side authorization in Apex
@AuraEnabled(cacheable=true)
public static Boolean canUserDelete() {
    return Schema.sObjectType.Account.isDeletable();
}
```

### Import Schema References (Prevent Hard-Coding)

```javascript
// ✅ Schema-aware imports — validates at deploy time
import ACCOUNT_OBJECT from '@salesforce/schema/Account';
import NAME_FIELD from '@salesforce/schema/Account.Name';
import INDUSTRY_FIELD from '@salesforce/schema/Account.Industry';

// ❌ Hard-coded strings — no compile-time validation
const fields = ['Account.Name', 'Account.Industry'];
```

### Secure Apex Methods

```apex
// Every @AuraEnabled method must enforce security
public with sharing class AccountController {
    
    @AuraEnabled(cacheable=true)
    public static List<Account> searchAccounts(String searchKey) {
        // Validate input
        if (String.isBlank(searchKey) || searchKey.length() < 2) {
            throw new AuraHandledException('Search term must be at least 2 characters.');
        }
        
        String safeKey = '%' + String.escapeSingleQuotes(searchKey) + '%';
        return [
            SELECT Id, Name, Industry 
            FROM Account 
            WHERE Name LIKE :safeKey 
            WITH SECURITY_ENFORCED 
            LIMIT 50
        ];
    }
}
```

## Testing with Jest

### Setup

```bash
# In your SFDX project
sf force lightning lwc test setup
npm install
```

### Basic Test

```javascript
import { createElement } from 'lwc';
import MyComponent from 'c/myComponent';

describe('c-my-component', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });
    
    it('displays greeting', () => {
        const element = createElement('c-my-component', { is: MyComponent });
        document.body.appendChild(element);
        
        const p = element.shadowRoot.querySelector('p');
        expect(p.textContent).toBe('Hello, World!');
    });
    
    it('updates greeting when property changes', async () => {
        const element = createElement('c-my-component', { is: MyComponent });
        element.name = 'Test';
        document.body.appendChild(element);
        
        // Wait for re-render
        await Promise.resolve();
        
        const p = element.shadowRoot.querySelector('p');
        expect(p.textContent).toBe('Hello, Test!');
    });
});
```

### Mocking Apex

```javascript
import { createElement } from 'lwc';
import AccountList from 'c/accountList';
import getAccounts from '@salesforce/apex/AccountController.getAccounts';

// Mock the Apex wire adapter
jest.mock('@salesforce/apex/AccountController.getAccounts', () => ({
    default: jest.fn()
}), { virtual: true });

const MOCK_ACCOUNTS = [
    { Id: '001000000000001', Name: 'Acme', Industry: 'Technology' },
    { Id: '001000000000002', Name: 'Global Corp', Industry: 'Finance' }
];

describe('c-account-list', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });
    
    it('displays accounts from wire', async () => {
        getAccounts.mockResolvedValue(MOCK_ACCOUNTS);
        
        const element = createElement('c-account-list', { is: AccountList });
        document.body.appendChild(element);
        
        // Wait for async wire resolution
        await Promise.resolve();
        await Promise.resolve();
        
        const rows = element.shadowRoot.querySelectorAll('tr');
        expect(rows.length).toBe(2);
    });
});
```

### Mocking Navigation

```javascript
import { createElement } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import MyNav from 'c/myNav';

// Create a mock for NavigationMixin
const mockNavigate = jest.fn();
NavigationMixin.Navigate = Symbol('Navigate');

describe('c-my-nav', () => {
    it('navigates to record page on click', async () => {
        const element = createElement('c-my-nav', { is: MyNav });
        element[NavigationMixin.Navigate] = mockNavigate;
        document.body.appendChild(element);
        
        const button = element.shadowRoot.querySelector('lightning-button');
        button.click();
        
        expect(mockNavigate).toHaveBeenCalledWith({
            type: 'standard__recordPage',
            attributes: {
                recordId: expect.any(String),
                objectApiName: 'Account',
                actionName: 'view'
            }
        });
    });
});
```

## SLDS and Styling

### Use SLDS Classes in Templates

```html
<template>
    <div class="slds-card">
        <div class="slds-card__header slds-grid">
            <header class="slds-media slds-media_center slds-has-flexi-truncate">
                <div class="slds-media__body">
                    <h2 class="slds-card__header-title">
                        <span>Account List</span>
                    </h2>
                </div>
            </header>
        </div>
        <div class="slds-card__body slds-card__body_inner">
            <!-- Content -->
        </div>
    </div>
</template>
```

### Component CSS (Scoped by Shadow DOM)

```css
/* myComponent.css — scoped to this component only */
:host {
    display: block;
    /* :host targets the component's root element */
}

.custom-header {
    font-size: var(--lwc-fontSize5); /* Use SLDS design tokens */
    color: var(--lwc-colorTextDefault);
    padding: var(--lwc-spacingMedium);
}

.error-state {
    border: 1px solid var(--lwc-colorBorderError);
    background-color: var(--lwc-colorBackgroundError);
}
```

> **Best Practice:** Use SLDS design tokens (`var(--lwc-*)`) instead of hard-coded values to maintain consistency with the Lightning Design System theme.

## Error Handling

### Structured Error Display

```javascript
import { LightningElement, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { reduceErrors } from 'c/ldsUtils';
import getData from '@salesforce/apex/MyController.getData';

export default class ErrorDemo extends LightningElement {
    error;
    
    @wire(getData)
    wiredData({ data, error }) {
        if (data) {
            this.processData(data);
            this.error = undefined;
        } else if (error) {
            this.error = reduceErrors(error);
        }
    }
    
    async handleAction() {
        try {
            await doSomething({ input: this.input });
            this.showToast('Success', 'Operation completed', 'success');
        } catch (error) {
            this.showToast('Error', reduceErrors(error).join(', '), 'error');
        }
    }
    
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
```

### Error Reducer Utility

```javascript
// ldsUtils.js — shared utility for error handling
export function reduceErrors(errors) {
    if (!Array.isArray(errors)) {
        errors = [errors];
    }
    
    return errors
        .filter(error => !!error)
        .map(error => {
            if (Array.isArray(error.body)) {
                return error.body.map(e => e.message);
            }
            if (error.body && typeof error.body.message === 'string') {
                return error.body.message;
            }
            if (typeof error.message === 'string') {
                return error.message;
            }
            return error.statusText || 'Unknown error';
        })
        .reduce((prev, curr) => prev.concat(curr), []);
}
```

## Accessibility

### ARIA Labels and Roles

```html
<template>
    <section aria-label="Account details">
        <lightning-input
            label="Account Name"
            value={accountName}
            onchange={handleChange}
            required>
        </lightning-input>
        
        <lightning-button
            label="Save"
            variant="brand"
            onclick={handleSave}
            aria-describedby="save-help">
        </lightning-button>
        <p id="save-help" class="slds-assistive-text">
            Saves the account record
        </p>
        
        <!-- Dynamic live region for status updates -->
        <div role="status" aria-live="polite" class="slds-assistive-text">
            {statusMessage}
        </div>
    </section>
</template>
```

### Keyboard Navigation

```javascript
handleKeyDown(event) {
    if (event.key === 'Enter' || event.key === ' ') {
        event.preventDefault();
        this.handleAction();
    }
    if (event.key === 'Escape') {
        this.handleClose();
    }
}
```

## Common Anti-Patterns

| Anti-Pattern | Why It's Bad | Better Approach |
|---|---|---|
| DOM manipulation (`querySelector` for data) | Fragile, bypasses framework | Use reactive properties and getters |
| Hard-coded field API names as strings | No compile-time validation | Import from `@salesforce/schema` |
| Calling Apex without error handling | Silent failures, bad UX | Always try/catch with toast notifications |
| Creating new objects/arrays in getters | Infinite re-render loops | Use constants or class properties |
| Inline styles | Inconsistent with SLDS | Use CSS classes and design tokens |
| Ignoring `key` in `for:each` | Poor rendering performance | Always set `key` to a unique identifier |
| `@track` on primitives | Unnecessary (reactive by default) | Only use for deep object observation |
| Not cleaning up in `disconnectedCallback` | Memory leaks, stale subscriptions | Unsubscribe, remove listeners |
| Mixing Aura and LWC patterns | Confusing, doesn't work | Follow LWC patterns exclusively |
| Not using `lwc:if/elseif/else` | Legacy `if:true` is deprecated | Use `lwc:if` (API v55.0+) |

---

## Further Reading

- [LWC Developer Guide: Best Practices](https://developer.salesforce.com/docs/platform/lwc/guide/get-started-best-practices.html)
- [LWC Performance Best Practices](https://developer.salesforce.com/docs/platform/lwc/guide/performance.html)
- [Testing Lightning Web Components](https://developer.salesforce.com/docs/platform/lwc/guide/testing.html)
- [SLDS Component Blueprints](https://www.lightningdesignsystem.com/components/overview/)
