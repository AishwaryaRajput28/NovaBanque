public with sharing class CreditScoreQueueable implements Queueable, Database.AllowsCallouts {
    private List<Id> applicationIds;
    public CreditScoreQueueable(List<Id> applicationIds) { this.applicationIds = applicationIds; }

    public void execute(QueueableContext context) {
        // PAN read and score write run through SystemAdminService (system context, documented)
        Map<Id, String> panByCustomer = SystemAdminService.getPANsByApplication(applicationIds);

        List<Customer__c> updates = new List<Customer__c>();
        for (Id customerId : panByCustomer.keySet()) {
            Integer score = fetchScore(panByCustomer.get(customerId));
            if (score != null) {
                updates.add(new Customer__c(Id = customerId, Credit_Score__c = score));
            }
        }
        SystemAdminService.updateCreditScores(updates);
    }

    // DEMO ONLY: httpbin echoes query params back, so we send a pseudo-score and read it from "args".
    @TestVisible
  public Integer fetchScore(String pan) {
        Integer demoScore = 600 + Math.mod(Math.abs((pan == null ? 'X' : pan).hashCode()), 300);
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Credit_Score_API/get?score=' + demoScore);
        req.setMethod('GET');
        req.setTimeout(60000);
        try {
            HttpResponse res = new Http().send(req);
            if (res.getStatusCode() == 200) {
                Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                Map<String, Object> args = (Map<String, Object>) body.get('args');
                return Integer.valueOf((String) args.get('score'));
            }
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Credit score callout failed: ' + e.getMessage());
        }
        return null;
    }
}