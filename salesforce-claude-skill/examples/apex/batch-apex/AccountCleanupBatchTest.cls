@isTest
private class AccountCleanupBatchTest {

    @TestSetup
    static void makeData() {
        List<Account> accounts = new List<Account>();

        // 5 accounts with old activity (should be deactivated)
        for (Integer i = 0; i < 5; i++) {
            accounts.add(new Account(
                Name = 'Old Account ' + i,
                Status__c = 'Active',
                Last_Activity_Date__c = Date.today().addYears(-3)
            ));
        }

        // 3 accounts with recent activity (should NOT be deactivated)
        for (Integer i = 0; i < 3; i++) {
            accounts.add(new Account(
                Name = 'Recent Account ' + i,
                Status__c = 'Active',
                Last_Activity_Date__c = Date.today().addDays(-30)
            ));
        }

        // 2 already inactive accounts (should NOT be touched)
        for (Integer i = 0; i < 2; i++) {
            accounts.add(new Account(
                Name = 'Inactive Account ' + i,
                Status__c = 'Inactive',
                Last_Activity_Date__c = Date.today().addYears(-5)
            ));
        }

        insert accounts;
    }

    @isTest
    static void testBatchDeactivatesOldAccounts() {
        Test.startTest();
        Database.executeBatch(new AccountCleanupBatch(), 200);
        Test.stopTest();

        // Old accounts should be deactivated
        List<Account> deactivated = [
            SELECT Id, Name, Status__c, Description
            FROM Account
            WHERE Name LIKE 'Old Account%'
        ];
        System.assertEquals(5, deactivated.size(), 'Should have 5 old accounts');
        for (Account acc : deactivated) {
            System.assertEquals('Inactive', acc.Status__c,
                acc.Name + ' should be Inactive');
            System.assert(acc.Description.contains('Auto-deactivated'),
                'Description should mention auto-deactivation');
        }
    }

    @isTest
    static void testBatchDoesNotTouchRecentAccounts() {
        Test.startTest();
        Database.executeBatch(new AccountCleanupBatch(), 200);
        Test.stopTest();

        List<Account> recent = [
            SELECT Status__c FROM Account WHERE Name LIKE 'Recent Account%'
        ];
        for (Account acc : recent) {
            System.assertEquals('Active', acc.Status__c,
                'Recent accounts should remain Active');
        }
    }

    @isTest
    static void testBatchDoesNotTouchInactiveAccounts() {
        Test.startTest();
        Database.executeBatch(new AccountCleanupBatch(), 200);
        Test.stopTest();

        List<Account> inactive = [
            SELECT Description FROM Account WHERE Name LIKE 'Inactive Account%'
        ];
        for (Account acc : inactive) {
            System.assert(acc.Description == null || !acc.Description.contains('Auto-deactivated'),
                'Already-inactive accounts should not be re-processed');
        }
    }
}
