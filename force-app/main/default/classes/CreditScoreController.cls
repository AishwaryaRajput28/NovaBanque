public with sharing class CreditScoreController {
    @AuraEnabled
    public static Integer refreshScore(Id customerId) {
        List<Customer__c> visible = [SELECT Id FROM Customer__c WHERE Id = :customerId WITH USER_MODE];
        if (visible.isEmpty()) {
            throw new AuraHandledException('You do not have access to this customer.');
        }
        String pan = SystemAdminService.getPANsByCustomer(new List<Id>{ customerId }).get(customerId);
        Integer score = CreditScoreCallout.fetchScore(pan);
        if (score == null) {
            throw new AuraHandledException('Credit bureau is unavailable. Try again later.');
        }
        SystemAdminService.updateCreditScores(
            new List<Customer__c>{ new Customer__c(Id = customerId, Credit_Score__c = score) });
        return score;
    }
}