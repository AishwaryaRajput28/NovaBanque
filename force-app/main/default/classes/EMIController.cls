public with sharing class EMIController {
    @AuraEnabled(cacheable=true)
    public static List<EMI_Schedule__c> getSchedule(Id loanAccountId) {
        return [SELECT Id, Due_Date__c, Amount__c, Principal__c, Interest__c, Status__c, Penalty__c
                FROM EMI_Schedule__c
                WHERE Loan_Account__c = :loanAccountId
                WITH USER_MODE
                ORDER BY Due_Date__c];
    }
}