public with sharing class MonthlyNPAClassification implements Database.Batchable<SObject>, Database.Stateful {

    private Map<String, Integer> countByCategory = new Map<String, Integer>();
    private Map<String, Decimal> outstandingByCategory = new Map<String, Decimal>();

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(
            [SELECT Id, Outstanding__c FROM Loan_Account__c WHERE Outstanding__c > 0]);
    }

    public void execute(Database.BatchableContext bc, List<Loan_Account__c> scope) {
        // Oldest unpaid, overdue EMI per loan account
        Map<Id, Date> oldestDue = new Map<Id, Date>();
        for (AggregateResult ar : [
                SELECT Loan_Account__c loanId, MIN(Due_Date__c) oldest
                FROM EMI_Schedule__c
                WHERE Loan_Account__c IN :scope AND Status__c != 'Paid' AND Due_Date__c < TODAY
                GROUP BY Loan_Account__c]) {
            oldestDue.put((Id) ar.get('loanId'), (Date) ar.get('oldest'));
        }

        List<Loan_Account__c> updates = new List<Loan_Account__c>();
        for (Loan_Account__c la : scope) {
            Integer dpd = oldestDue.containsKey(la.Id)
                ? CollectionService.calculateDPD(oldestDue.get(la.Id)) : 0;
            String category = NPAClassifier.classify(dpd);

            updates.add(new Loan_Account__c(Id = la.Id, DPD__c = dpd, NPA_Category__c = category));

            countByCategory.put(category,
                (countByCategory.containsKey(category) ? countByCategory.get(category) : 0) + 1);
            outstandingByCategory.put(category,
                (outstandingByCategory.containsKey(category) ? outstandingByCategory.get(category) : 0)
                + la.Outstanding__c);
        }

        if (!updates.isEmpty() && Schema.sObjectType.Loan_Account__c.isUpdateable()) {
            update Security.stripInaccessible(AccessType.UPDATABLE, updates).getRecords();
        }
    }

    public void finish(Database.BatchableContext bc) {
        // RBI summary report, emailed to the user who ran the job
        String body = 'RBI NPA Classification Summary\n\n';
        for (String category : new List<String>{ 'Standard', 'Sub-Standard', 'Doubtful', 'Loss' }) {
            Integer cnt = countByCategory.containsKey(category) ? countByCategory.get(category) : 0;
            Decimal amt = outstandingByCategory.containsKey(category) ? outstandingByCategory.get(category) : 0;
            body += category + ': ' + cnt + ' loans, outstanding ' + amt + '\n';
        }
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(new List<String>{ UserInfo.getUserEmail() });
        mail.setSubject('Monthly NPA Classification Report');
        mail.setPlainTextBody(body);
        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail }, false);
    }
}