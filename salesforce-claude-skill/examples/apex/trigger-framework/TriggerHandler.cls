/**
 * TriggerHandler - Base class for all trigger handlers.
 * Provides a clean framework for trigger logic separation.
 * 
 * Usage:
 *   1. Create a handler class extending TriggerHandler
 *   2. Override the methods you need (beforeInsert, afterUpdate, etc.)
 *   3. Call TriggerHandler.run() from your trigger
 */
public virtual class TriggerHandler {

    // Static map to track handler recursion
    private static Map<String, Integer> executionCounts = new Map<String, Integer>();
    private static final Integer DEFAULT_MAX_RECURSION = 1;

    // Current trigger context variables
    @TestVisible
    protected List<SObject> triggerNew;
    @TestVisible
    protected List<SObject> triggerOld;
    @TestVisible
    protected Map<Id, SObject> triggerNewMap;
    @TestVisible
    protected Map<Id, SObject> triggerOldMap;

    public TriggerHandler() {
        this.triggerNew = Trigger.new;
        this.triggerOld = Trigger.old;
        this.triggerNewMap = Trigger.newMap;
        this.triggerOldMap = Trigger.oldMap;
    }

    /**
     * Main entry point. Call from the trigger:
     *   new AccountTriggerHandler().run();
     */
    public void run() {
        String handlerName = getHandlerName();

        // Recursion guard
        if (!canExecute(handlerName)) {
            return;
        }
        incrementCount(handlerName);

        // Dispatch to the correct method
        switch on Trigger.operationType {
            when BEFORE_INSERT  { this.beforeInsert(this.triggerNew); }
            when BEFORE_UPDATE  { this.beforeUpdate(this.triggerNew, this.triggerOldMap); }
            when BEFORE_DELETE  { this.beforeDelete(this.triggerOld); }
            when AFTER_INSERT   { this.afterInsert(this.triggerNew, this.triggerNewMap); }
            when AFTER_UPDATE   { this.afterUpdate(this.triggerNew, this.triggerOldMap); }
            when AFTER_DELETE   { this.afterDelete(this.triggerOld, this.triggerOldMap); }
            when AFTER_UNDELETE { this.afterUndelete(this.triggerNew); }
        }
    }

    // ------------------------------------------------------------------
    // Override these methods in your handler subclass
    // ------------------------------------------------------------------

    protected virtual void beforeInsert(List<SObject> newRecords) {}
    protected virtual void beforeUpdate(List<SObject> newRecords, Map<Id, SObject> oldMap) {}
    protected virtual void beforeDelete(List<SObject> oldRecords) {}
    protected virtual void afterInsert(List<SObject> newRecords, Map<Id, SObject> newMap) {}
    protected virtual void afterUpdate(List<SObject> newRecords, Map<Id, SObject> oldMap) {}
    protected virtual void afterDelete(List<SObject> oldRecords, Map<Id, SObject> oldMap) {}
    protected virtual void afterUndelete(List<SObject> newRecords) {}

    // ------------------------------------------------------------------
    // Recursion control
    // ------------------------------------------------------------------

    private String getHandlerName() {
        return String.valueOf(this).split(':')[0];
    }

    private Boolean canExecute(String handlerName) {
        Integer count = executionCounts.get(handlerName);
        return count == null || count < DEFAULT_MAX_RECURSION;
    }

    private void incrementCount(String handlerName) {
        Integer current = executionCounts.get(handlerName);
        executionCounts.put(handlerName, current == null ? 1 : current + 1);
    }

    /** Reset recursion counts (useful in tests). */
    @TestVisible
    private static void resetCounts() {
        executionCounts.clear();
    }

    /**
     * Helper: check if a specific field changed on a record.
     */
    protected Boolean fieldChanged(SObject newRecord, SObject oldRecord, SObjectField field) {
        return oldRecord != null && newRecord.get(field) != oldRecord.get(field);
    }
}
