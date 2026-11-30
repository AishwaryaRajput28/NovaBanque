public with sharing class CreditScoreRefresher implements Queueable, Database.AllowsCallouts {

    private static final Integer CHUNK_SIZE = 50;   // keeps callouts well under the limit of 100
    private List<Id> remaining;

    public CreditScoreRefresher(List<Id> customerIds) {
        this.remaining = customerIds;
    }

    // Entry point: queue a refresh for every customer
    public static Id runForAllCustomers() {
        List<Id> ids = new List<Id>();
        for (Customer__c c : [SELECT Id FROM Customer__c LIMIT 10000]) {
            ids.add(c.Id);
        }
        return ids.isEmpty() ? null : System.enqueueJob(new CreditScoreRefresher(ids));
    }

    public void execute(QueueableContext context) {
        List<Id> current = new List<Id>();
        List<Id> rest = new List<Id>();
        for (Integer i = 0; i < remaining.size(); i++) {
            if (i < CHUNK_SIZE) {
                current.add(remaining[i]);
            } else {
                rest.add(remaining[i]);
            }
        }

        Map<Id, String> pans = SystemAdminService.getPANsByCustomer(current);
        CreditScoreQueueable scorer = new CreditScoreQueueable(new List<Id>());

        List<Customer__c> updates = new List<Customer__c>();
        for (Id customerId : pans.keySet()) {
            Integer score = scorer.fetchScore(pans.get(customerId));
            if (score != null) {
                updates.add(new Customer__c(Id = customerId, Credit_Score__c = score));
            }
        }
        SystemAdminService.updateCreditScores(updates);

        // Chain the next chunk (a test transaction cannot chain)
        if (!rest.isEmpty() && !Test.isRunningTest()) {
            System.enqueueJob(new CreditScoreRefresher(rest));
        }
    }
}