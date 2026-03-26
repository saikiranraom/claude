/**
 * AccountCleanupBatch - Batch Apex example.
 * Deactivates accounts that have had no activity for 2+ years.
 * Schedule: System.schedule('Nightly Cleanup', '0 0 2 * * ?', new AccountCleanupScheduler());
 */
public with sharing class AccountCleanupBatch implements Database.Batchable<SObject>,
                                                          Database.Stateful {

    private Integer totalProcessed = 0;
    private Integer totalUpdated = 0;
    private List<String> errors = new List<String>();

    /**
     * Start: Define the scope of records to process.
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        Date cutoffDate = Date.today().addYears(-2);

        return Database.getQueryLocator([
            SELECT Id, Name, Status__c, Last_Activity_Date__c
            FROM Account
            WHERE Status__c = 'Active'
              AND (Last_Activity_Date__c < :cutoffDate
                   OR Last_Activity_Date__c = null)
            ORDER BY Name
        ]);
    }

    /**
     * Execute: Process each batch of records (default 200).
     */
    public void execute(Database.BatchableContext bc, List<Account> scope) {
        totalProcessed += scope.size();

        for (Account acc : scope) {
            acc.Status__c = 'Inactive';
            acc.Description = (acc.Description != null ? acc.Description + '\n' : '')
                + 'Auto-deactivated on ' + Date.today().format() + ' due to inactivity.';
        }

        List<Database.SaveResult> results = Database.update(scope, false);

        for (Integer i = 0; i < results.size(); i++) {
            if (results[i].isSuccess()) {
                totalUpdated++;
            } else {
                for (Database.Error err : results[i].getErrors()) {
                    errors.add(scope[i].Name + ': ' + err.getMessage());
                }
            }
        }
    }

    /**
     * Finish: Send summary email to admin.
     */
    public void finish(Database.BatchableContext bc) {
        String body = 'Account Cleanup Batch Complete\n\n'
            + 'Total Processed: ' + totalProcessed + '\n'
            + 'Total Updated: ' + totalUpdated + '\n'
            + 'Total Errors: ' + errors.size() + '\n';

        if (!errors.isEmpty()) {
            body += '\nErrors:\n' + String.join(errors, '\n');
        }

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(new List<String>{ getAdminEmail() });
        mail.setSubject('Account Cleanup Batch Results');
        mail.setPlainTextBody(body);
        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
    }

    private String getAdminEmail() {
        return [SELECT Email FROM User WHERE Profile.Name = 'System Administrator'
                AND IsActive = true LIMIT 1].Email;
    }
}
