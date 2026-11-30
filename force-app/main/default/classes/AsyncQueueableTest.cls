@IsTest
private class AsyncQueueableTest {

    private class ScoreMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"args":{"score":"780"}}');
            return res;
        }
    }

    @IsTest
    static void refresherUpdatesScores() {
        Customer__c c = new Customer__c(Name = 'Score Cust', PAN_Number__c = 'ABCDE1234F');
        insert c;
        Test.setMock(HttpCalloutMock.class, new ScoreMock());

        Test.startTest();
        System.enqueueJob(new CreditScoreRefresher(new List<Id>{ c.Id }));
        Test.stopTest();

        System.assertEquals(780,
            [SELECT Credit_Score__c FROM Customer__c WHERE Id = :c.Id].Credit_Score__c);
    }

    @IsTest
    static void refresherEntryPointQueuesJob() {
        insert new Customer__c(Name = 'Entry Cust', PAN_Number__c = 'ABCDE1234F');
        Test.setMock(HttpCalloutMock.class, new ScoreMock());

        Test.startTest();
        Id jobId = CreditScoreRefresher.runForAllCustomers();
        Test.stopTest();

        System.assertNotEquals(null, jobId);
    }
}