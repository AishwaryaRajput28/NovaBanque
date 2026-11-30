@IsTest
private class TestDataFactoryTest {

    @IsTest
    static void factoryBuildsLinkedRecords() {
        Customer__c c = TestDataFactory.createCustomer(true);
        Loan_Application__c app = TestDataFactory.createLoanApplication(c.Id, 200000, true);
        Loan_Account__c la = TestDataFactory.createLoanAccount(app.Id, true);
        List<EMI_Schedule__c> emis = TestDataFactory.createEMISchedule(la.Id, 3, 0);
        Payment__c p = TestDataFactory.createPayment(emis[0].Id, 10000);

        System.assertNotEquals(null, c.Id);
        System.assertNotEquals(null, app.Id);
        System.assertEquals(3, emis.size());
        System.assertNotEquals(null, p.Id);
    }

    @IsTest
    static void factoryCreatesUniquePANs() {
        List<Customer__c> customers = new List<Customer__c>{
            TestDataFactory.createCustomer(false), TestDataFactory.createCustomer(false) };
        insert customers;   // would throw DUPLICATE_VALUE if the PANs matched
        System.assertEquals(2, customers.size());
    }
}