@IsTest
private class LwcControllersTest {

    private class ScoreMock implements HttpCalloutMock {
        Integer code;
        ScoreMock(Integer code) { this.code = code; }
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(code);
            res.setBody('{"args":{"score":"780"}}');
            return res;
        }
    }

    @IsTest
    static void emiControllerReturnsSchedule() {
        Customer__c c = TestDataFactory.createCustomer(true);
        Loan_Application__c app = TestDataFactory.createLoanApplication(c.Id, 100000, true);
        Loan_Account__c la = TestDataFactory.createLoanAccount(app.Id, true);
        TestDataFactory.createEMISchedule(la.Id, 3, 0);

        System.assertEquals(3, EMIController.getSchedule(la.Id).size());
    }

    @IsTest
    static void emiControllerReturnsNothingForUnknownLoan() {
        Loan_Account__c la = TestDataFactory.createLoanAccount(null, true);
        System.assertEquals(0, EMIController.getSchedule(la.Id).size());
    }

    @IsTest
    static void creditScoreRefreshUpdatesScore() {
        Customer__c c = TestDataFactory.createCustomer(true);
        Test.setMock(HttpCalloutMock.class, new ScoreMock(200));

        Test.startTest();
        Integer score = CreditScoreController.refreshScore(c.Id);
        Test.stopTest();

        System.assertEquals(780, score);
        System.assertEquals(780,
            [SELECT Credit_Score__c FROM Customer__c WHERE Id = :c.Id].Credit_Score__c);
    }

    @IsTest
    static void creditScoreRefreshFailsWhenBureauIsDown() {
        Customer__c c = TestDataFactory.createCustomer(true);
        Test.setMock(HttpCalloutMock.class, new ScoreMock(500));
        Boolean thrown = false;

        Test.startTest();
        try {
            CreditScoreController.refreshScore(c.Id);
        } catch (AuraHandledException e) {
            thrown = true;
        }
        Test.stopTest();

        System.assert(thrown, 'An unavailable bureau must raise an error.');
    }

    @IsTest
    static void collectionDashboardReturnsMyCasesAndCollections() {
        Customer__c c = TestDataFactory.createCustomer(true);
        Loan_Application__c app = TestDataFactory.createLoanApplication(c.Id, 100000, true);
        Loan_Account__c la = TestDataFactory.createLoanAccount(app.Id, true);
        List<EMI_Schedule__c> emis = TestDataFactory.createEMISchedule(la.Id, 1, 0);
        TestDataFactory.createPayment(emis[0].Id, 5000);
        insert new Collection_Case__c(
            Loan_Account__c = la.Id, Overdue_Amount__c = 10000, DPD__c = 45,
            Bucket__c = '30', Status__c = 'Open', Collector__c = UserInfo.getUserId());

        System.assertEquals(1, CollectionDashboardController.getMyCases().size());
        System.assertEquals(5000, CollectionDashboardController.getTodayCollected());
    }

    @IsTest
    static void collectionDashboardIsEmptyWithoutCases() {
        System.assertEquals(0, CollectionDashboardController.getMyCases().size());
        System.assertEquals(0, CollectionDashboardController.getTodayCollected());
    }
}