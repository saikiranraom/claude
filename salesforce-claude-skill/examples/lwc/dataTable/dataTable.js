import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getContacts from '@salesforce/apex/ContactController.getContacts';

const COLUMNS = [
    {
        label: 'Name',
        fieldName: 'contactUrl',
        type: 'url',
        typeAttributes: {
            label: { fieldName: 'Name' },
            target: '_blank'
        },
        sortable: true
    },
    { label: 'Email', fieldName: 'Email', type: 'email', sortable: true },
    { label: 'Phone', fieldName: 'Phone', type: 'phone' },
    { label: 'Title', fieldName: 'Title', type: 'text', sortable: true },
    {
        label: 'Created',
        fieldName: 'CreatedDate',
        type: 'date',
        typeAttributes: {
            year: 'numeric',
            month: 'short',
            day: '2-digit'
        },
        sortable: true
    },
    {
        type: 'action',
        typeAttributes: {
            rowActions: [
                { label: 'View', name: 'view' },
                { label: 'Edit', name: 'edit' }
            ]
        }
    }
];

export default class DataTable extends NavigationMixin(LightningElement) {
    @api recordId; // Account record ID from record page

    columns = COLUMNS;
    contacts = [];
    error;
    isLoading = true;
    searchTerm = '';
    sortedBy = 'Name';
    sortedDirection = 'asc';

    @wire(getContacts, { accountId: '$recordId' })
    wiredContacts({ data, error }) {
        this.isLoading = false;
        if (data) {
            // Add URL field for navigation
            this.contacts = data.map((contact) => ({
                ...contact,
                contactUrl: `/lightning/r/Contact/${contact.Id}/view`
            }));
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.contacts = [];
        }
    }

    get filteredContacts() {
        if (!this.searchTerm) {
            return this.contacts;
        }
        const term = this.searchTerm.toLowerCase();
        return this.contacts.filter(
            (contact) =>
                (contact.Name && contact.Name.toLowerCase().includes(term)) ||
                (contact.Email && contact.Email.toLowerCase().includes(term)) ||
                (contact.Title && contact.Title.toLowerCase().includes(term))
        );
    }

    get hasContacts() {
        return this.filteredContacts && this.filteredContacts.length > 0;
    }

    get errorMessage() {
        if (!this.error) return '';
        return this.error.body ? this.error.body.message : 'An error occurred';
    }

    handleSearch(event) {
        this.searchTerm = event.target.value;
    }

    handleSort(event) {
        const { fieldName, sortDirection } = event.detail;
        this.sortedBy = fieldName;
        this.sortedDirection = sortDirection;

        const clonedData = [...this.contacts];
        clonedData.sort(this.sortBy(fieldName, sortDirection === 'asc' ? 1 : -1));
        this.contacts = clonedData;
    }

    sortBy(field, reverse) {
        const key = (a) => {
            const value = a[field];
            return typeof value === 'string' ? value.toLowerCase() : value;
        };
        return (a, b) => {
            const aVal = key(a) || '';
            const bVal = key(b) || '';
            return reverse * ((aVal > bVal) - (bVal > aVal));
        };
    }

    handleRowAction(event) {
        const action = event.detail.action;
        const row = event.detail.row;

        switch (action.name) {
            case 'view':
                this[NavigationMixin.Navigate]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: row.Id,
                        objectApiName: 'Contact',
                        actionName: 'view'
                    }
                });
                break;
            case 'edit':
                this[NavigationMixin.Navigate]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: row.Id,
                        objectApiName: 'Contact',
                        actionName: 'edit'
                    }
                });
                break;
            default:
                this.showToast('Error', 'Unknown action', 'error');
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }
}
