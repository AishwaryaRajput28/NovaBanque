public with sharing class LoanApplicationTriggerHandler {

    public static void validateEligibility(List<Loan_Application__c> applications) {
        for (Loan_Application__c app : applications) {
            if (app.Amount__c != null && app.Amount__c < 10000) {
                app.addError('Loan amount must be at least Rs. 10,000.');
            }
            if (app.Amount__c != null && app.Amount__c > 5000000) {
                app.addError('Loan amount cannot exceed Rs. 50,00,000.');
            }
        }
    }

    public static void handleCreditScore(List<Loan_Application__c> newApps,
                                         Map<Id, Loan_Application__c> oldMap) {
        List<Id> toProcess = new List<Id>();
        for (Loan_Application__c app : newApps) {
            Loan_Application__c oldApp = oldMap.get(app.Id);
            if (app.Status__c == 'Under Review' && oldApp.Status__c != 'Under Review') {
                toProcess.add(app.Id);
            }
        }
        if (!toProcess.isEmpty()) {
            System.enqueueJob(new CreditScoreQueueable(toProcess));
        }
    }
}