public with sharing class CollectionDashboardController {

    @AuraEnabled(cacheable=true)
    public static List<Collection_Case__c> getMyCases() {
        return [SELECT Id, Loan_Account__c, Loan_Account__r.Name, Overdue_Amount__c, DPD__c, Bucket__c, Status__c
                FROM Collection_Case__c
                WHERE Collector__c = :UserInfo.getUserId() AND Status__c != 'Closed'
                WITH USER_MODE
                ORDER BY DPD__c DESC
                LIMIT 200];
    }

    @AuraEnabled(cacheable=true)
    public static Decimal getTodayCollected() {
        Set<Id> loanIds = new Set<Id>();
        for (Collection_Case__c c : getMyCases()) {
            loanIds.add(c.Loan_Account__c);
        }
        if (loanIds.isEmpty()) return 0;
        AggregateResult ar = [SELECT SUM(Paid_Amount__c) total FROM Payment__c
                              WHERE Payment_Date__c = TODAY AND EMI_Schedule__r.Loan_Account__c IN :loanIds
                              WITH USER_MODE];
        Decimal total = (Decimal) ar.get('total');
        return total == null ? 0 : total;
    }
}