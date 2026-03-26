/**
 * AccountTriggerHandler - Concrete trigger handler for Account.
 * Demonstrates how to extend TriggerHandler for a specific object.
 */
public with sharing class AccountTriggerHandler extends TriggerHandler {

    /**
     * Before Insert: Set default field values for new accounts.
     */
    protected override void beforeInsert(List<SObject> newRecords) {
        List<Account> accounts = (List<Account>) newRecords;
        setDefaults(accounts);
    }

    /**
     * Before Update: Validate required fields based on type.
     */
    protected override void beforeUpdate(List<SObject> newRecords, Map<Id, SObject> oldMap) {
        List<Account> accounts = (List<Account>) newRecords;
        Map<Id, Account> oldAccounts = (Map<Id, Account>) oldMap;
        validateCustomerAccounts(accounts);
    }

    /**
     * After Insert: Create default contact and task for new accounts.
     */
    protected override void afterInsert(List<SObject> newRecords, Map<Id, SObject> newMap) {
        List<Account> accounts = (List<Account>) newRecords;
        createDefaultContacts(accounts);
    }

    /**
     * After Update: Sync account name changes to related contacts.
     */
    protected override void afterUpdate(List<SObject> newRecords, Map<Id, SObject> oldMap) {
        List<Account> accounts = (List<Account>) newRecords;
        Map<Id, Account> oldAccounts = (Map<Id, Account>) oldMap;
        syncNameChangesToContacts(accounts, oldAccounts);
    }

    // ------------------------------------------------------------------
    // Private helper methods (bulkified)
    // ------------------------------------------------------------------

    private void setDefaults(List<Account> accounts) {
        for (Account acc : accounts) {
            if (String.isBlank(acc.Industry)) {
                acc.Industry = 'Other';
            }
            if (String.isBlank(acc.Rating)) {
                acc.Rating = 'Warm';
            }
        }
    }

    private void validateCustomerAccounts(List<Account> accounts) {
        for (Account acc : accounts) {
            if (acc.Type == 'Customer' && String.isBlank(acc.Phone)) {
                acc.addError('Phone number is required for Customer accounts.');
            }
        }
    }

    private void createDefaultContacts(List<Account> accounts) {
        List<Contact> newContacts = new List<Contact>();
        for (Account acc : accounts) {
            newContacts.add(new Contact(
                FirstName = 'Primary',
                LastName = 'Contact',
                AccountId = acc.Id,
                Description = 'Auto-created default contact for ' + acc.Name
            ));
        }
        if (!newContacts.isEmpty()) {
            insert newContacts;
        }
    }

    private void syncNameChangesToContacts(List<Account> accounts, Map<Id, Account> oldMap) {
        Set<Id> changedAccountIds = new Set<Id>();
        for (Account acc : accounts) {
            Account oldAcc = oldMap.get(acc.Id);
            if (fieldChanged(acc, oldAcc, Account.Name)) {
                changedAccountIds.add(acc.Id);
            }
        }

        if (changedAccountIds.isEmpty()) {
            return;
        }

        List<Contact> contactsToUpdate = [
            SELECT Id, AccountId, Description
            FROM Contact
            WHERE AccountId IN :changedAccountIds
        ];

        Map<Id, Account> accountMap = new Map<Id, Account>(accounts);
        for (Contact con : contactsToUpdate) {
            Account acc = accountMap.get(con.AccountId);
            if (acc != null) {
                con.Description = 'Account: ' + acc.Name + ' (updated ' + Date.today() + ')';
            }
        }

        if (!contactsToUpdate.isEmpty()) {
            update contactsToUpdate;
        }
    }
}
