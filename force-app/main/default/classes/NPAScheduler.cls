public with sharing class NPAScheduler implements Schedulable {
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new MonthlyNPAClassification(), 200);
    }
}