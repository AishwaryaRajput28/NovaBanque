@IsTest
private class LoanApplicationTriggerTest {

    private class MockHttp implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"args":{"score":"780"}}');
            return res;
        }
    }

    private static Customer__c makeCustomer(String name) {
        Customer__c c = new Customer__c(Name = name, PAN_Number__c = 'ABCDE1234F');
        insert c;
        return c;
    }

    private static Loan_Application__c makeApp(Id customerId, Decimal amount) {
        return new Loan_Application__c(
            Customer__c = customerId,
            Amount__c = amount,
            Type__c = 'Personal Loan',
            Status__c = 'Draft');
    }

    @IsTest
    static void rejectsAmountAboveLimit() {
        Customer__c c = makeCustomer('Cust A');
        Database.SaveResult sr = Database.insert(makeApp(c.Id, 6000000), false);
        System.assert(!sr.isSuccess(), 'Amount above 50L should be rejected.');
    }

    @IsTest
    static void rejectsAmountBelowMinimum() {
        Customer__c c = makeCustomer('Cust B');
        Database.SaveResult sr = Database.insert(makeApp(c.Id, 5000), false);
        System.assert(!sr.isSuccess(), 'Amount below 10,000 should be rejected.');
    }

    @IsTest
    static void acceptsValidAmount() {
        Customer__c c = makeCustomer('Cust C');
        Database.SaveResult sr = Database.insert(makeApp(c.Id, 200000), false);
        System.assert(sr.isSuccess(), 'A valid amount should be accepted.');
    }
        @IsTest
    static void underReviewTriggersCreditScore() {
        List<Customer__c> customers = new List<Customer__c>();
        for (Integer i = 0; i < 20; i++) {
            // Unique, valid-format PAN per customer: 5 letters, 4 digits, 1 letter
            customers.add(new Customer__c(
                Name = 'Bulk ' + i,
                PAN_Number__c = 'ABCDE' + String.valueOf(1000 + i) + 'F'));
        }
        insert customers;

        List<Loan_Application__c> apps = new List<Loan_Application__c>();
        for (Customer__c c : customers) {
            apps.add(makeApp(c.Id, 100000));
        }
        insert apps;

        Test.setMock(HttpCalloutMock.class, new MockHttp());
        Test.startTest();
        for (Loan_Application__c a : apps) {
            a.Status__c = 'Under Review';
        }
        update apps;
        Test.stopTest();

        System.assertEquals(20,
            [SELECT COUNT() FROM Customer__c WHERE Credit_Score__c = 780]);
    }
}