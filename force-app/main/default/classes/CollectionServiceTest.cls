@IsTest
private class CollectionServiceTest {

    private static Id makeLoanWithEmi(Integer daysOverdue) {
        Loan_Account__c la = new Loan_Account__c(Name = 'Loan ' + daysOverdue, Outstanding__c = 100000);
        insert la;
        insert new EMI_Schedule__c(
            Loan_Account__c = la.Id, Amount__c = 10000, Principal__c = 9000, Interest__c = 1000,
            Due_Date__c = Date.today().addDays(-daysOverdue), Status__c = 'Upcoming');
        return la.Id;
    }

    @IsTest
    static void calculatesDpdAndPenalty() {
        System.assertEquals(0, CollectionService.calculateDPD(Date.today().addDays(5)));
        System.assertEquals(10, CollectionService.calculateDPD(Date.today().addDays(-10)));
        System.assertEquals(0, CollectionService.calculatePenalty(10000, 0));
        System.assertEquals(65.75, CollectionService.calculatePenalty(10000, 10));  // 10000*24%/365*10
    }

    @IsTest
    static void bucketsAreCorrect() {
        System.assertEquals('<30', CollectionService.bucket(10));
        System.assertEquals('30', CollectionService.bucket(30));
        System.assertEquals('60', CollectionService.bucket(75));
        System.assertEquals('90+', CollectionService.bucket(95));
    }

    @IsTest
    static void overdueCreatesEscalatedCase() {
        Id loanId = makeLoanWithEmi(95);
        Test.startTest();
        CollectionService.processAllOverdue();
        Test.stopTest();

        Collection_Case__c cc = [SELECT DPD__c, Bucket__c, Status__c, Overdue_Amount__c
                                 FROM Collection_Case__c WHERE Loan_Account__c = :loanId];
        System.assertEquals('90+', cc.Bucket__c);
        System.assertEquals('Escalated', cc.Status__c);
        System.assertEquals(10000, cc.Overdue_Amount__c);

        EMI_Schedule__c emi = [SELECT Status__c, Penalty__c FROM EMI_Schedule__c WHERE Loan_Account__c = :loanId];
        System.assertEquals('Overdue', emi.Status__c);
        System.assert(emi.Penalty__c > 0);

        System.assertEquals('Sub-Standard',
            [SELECT NPA_Category__c FROM Loan_Account__c WHERE Id = :loanId].NPA_Category__c);
    }

    @IsTest
    static void runningTwiceDoesNotDuplicateCases() {
        Id loanId = makeLoanWithEmi(40);
        CollectionService.processAllOverdue();
        CollectionService.processAllOverdue();
        System.assertEquals(1, [SELECT COUNT() FROM Collection_Case__c WHERE Loan_Account__c = :loanId]);
    }

    @IsTest
    static void paidEmiIsIgnored() {
        Loan_Account__c la = new Loan_Account__c(Name = 'Paid Loan', Outstanding__c = 1000);
        insert la;
        insert new EMI_Schedule__c(Loan_Account__c = la.Id, Amount__c = 1000, Principal__c = 900,
            Interest__c = 100, Due_Date__c = Date.today().addDays(-50), Status__c = 'Paid');
        CollectionService.processAllOverdue();
        System.assertEquals(0, [SELECT COUNT() FROM Collection_Case__c WHERE Loan_Account__c = :la.Id]);
    }
}