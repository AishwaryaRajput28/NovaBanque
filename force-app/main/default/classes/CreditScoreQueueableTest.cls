@IsTest
private class CreditScoreQueueableTest {
    private class MockHttp implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"args":{"score":"780"}}');
            return res;
        }
    }
    @IsTest static void updatesCustomerScore() {
        Customer__c c = new Customer__c(Name = 'Test', PAN_Number__c = 'ABCDE1234F' /* add required fields */);
        insert c;
        Loan_Application__c app = new Loan_Application__c(Customer__c = c.Id, Amount__c = 100000,
            Type__c = 'Personal Loan', Status__c = 'Draft' /* add required fields */);
        insert app;
        Test.setMock(HttpCalloutMock.class, new MockHttp());
        Test.startTest();
        System.enqueueJob(new CreditScoreQueueable(new List<Id>{ app.Id }));
        Test.stopTest();
        System.assertEquals(780, [SELECT Credit_Score__c FROM Customer__c WHERE Id = :c.Id].Credit_Score__c);
    }
}