/**
 * AccountTrigger - Single trigger per object, delegates to handler.
 * This is the only Apex trigger for Account.
 */
trigger AccountTrigger on Account (
    before insert, before update, before delete,
    after insert, after update, after delete, after undelete
) {
    new AccountTriggerHandler().run();
}
