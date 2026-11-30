@IsTest
private class HighValueLoanSharingServiceTest {

    private static User makeCreditHead() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        String uniq = String.valueOf(System.currentTimeMillis());
        User u = new User(
            LastName = 'CreditHead', Alias = 'crhead',
            Email = 'credithead' + uniq + '@example.com',
            Username = 'credithead' + uniq + '@novabanque.test',
            ProfileId = p.Id, TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_IN', EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US');
        insert u;
        return u;
    }

    private static Customer__c makeCustomer() {
        Customer__c c = new Customer__c(Name = 'Share Test', PAN_Number__c = 'ABCDE1234F');
        insert c;
        return c;
    }

    private static Loan_Application__c loan(Id customerId, Decimal amount) {
        // Not inserted: the service only reads Amount__c and Customer__c
        return new Loan_Application__c(Customer__c = customerId, Amount__c = amount,
            Type__c = 'Home Loan', Status__c = 'Draft');
    }

    @IsTest
    static void sharesLoanAboveLimit() {
        User head = makeCreditHead();
        HighValueLoanSharingService.creditHeadUsername = head.Username;
        Customer__c c = makeCustomer();

        Test.startTest();
        HighValueLoanSharingService.shareHighValueLoans(
            new List<Loan_Application__c>{ loan(c.Id, 6000000) });
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Customer__Share
            WHERE ParentId = :c.Id AND UserOrGroupId = :head.Id AND RowCause = 'Manual']);
    }

    @IsTest
    static void doesNotShareLoanAtOrBelowLimit() {
        User head = makeCreditHead();
        HighValueLoanSharingService.creditHeadUsername = head.Username;
        Customer__c c = makeCustomer();

        HighValueLoanSharingService.shareHighValueLoans(
            new List<Loan_Application__c>{ loan(c.Id, 5000000) });

        System.assertEquals(0, [SELECT COUNT() FROM Customer__Share
            WHERE ParentId = :c.Id AND UserOrGroupId = :head.Id]);
    }

    @IsTest
    static void runningTwiceDoesNotDuplicate() {
        User head = makeCreditHead();
        HighValueLoanSharingService.creditHeadUsername = head.Username;
        Customer__c c = makeCustomer();
        List<Loan_Application__c> loans = new List<Loan_Application__c>{ loan(c.Id, 7000000) };

        HighValueLoanSharingService.shareHighValueLoans(loans);
        HighValueLoanSharingService.shareHighValueLoans(loans);

        System.assertEquals(1, [SELECT COUNT() FROM Customer__Share
            WHERE ParentId = :c.Id AND UserOrGroupId = :head.Id AND RowCause = 'Manual']);
    }

    @IsTest
    static void missingCreditHeadDoesNotThrow() {
        HighValueLoanSharingService.creditHeadUsername = 'nobody' + System.currentTimeMillis() + '@novabanque.test';
        Customer__c c = makeCustomer();
        HighValueLoanSharingService.shareHighValueLoans(
            new List<Loan_Application__c>{ loan(c.Id, 6000000) });
        System.assertEquals(0, [SELECT COUNT() FROM Customer__Share WHERE ParentId = :c.Id AND RowCause = 'Manual']);
    }

    @IsTest
    static void nullAndEmptyInputsAreIgnored() {
        HighValueLoanSharingService.shareHighValueLoans(new List<Loan_Application__c>());
        HighValueLoanSharingService.shareHighValueLoans(
            new List<Loan_Application__c>{ new Loan_Application__c(Amount__c = null) });
        System.assert(true);
    }
}