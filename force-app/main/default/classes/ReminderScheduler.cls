public with sharing class ReminderScheduler implements Schedulable {
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new EMIReminderBatch(), 200);
    }
}