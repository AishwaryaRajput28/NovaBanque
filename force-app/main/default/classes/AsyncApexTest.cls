@IsTest
private class AsyncApexTest {

    private static Loan_Account__c loanWithEmi(Integer daysOverdue) {
        Loan_Account__c la = new Loan_Account__c(
            Name = 'Async Loan ' + daysOverdue, Outstanding__c = 100000);
        insert la;
        insert new EMI_Schedule__c(
            Loan_Account__c = la.Id, Amount__c = 10000, Principal__c = 9000,
            Interest__c = 1000, Due_Date__c = Date.today().addDays(-daysOverdue),
            Status__c = 'Upcoming');
        return la;
    }

    @IsTest
    static void npaBatchClassifiesLoans() {
        Loan_Account__c overdue = loanWithEmi(95);
        Loan_Account__c clean = new Loan_Account__c(Name = 'Clean Loan', Outstanding__c = 5000);
        insert clean;

        Test.startTest();
        Database.executeBatch(new MonthlyNPAClassification(), 200);
        Test.stopTest();

        System.assertEquals('Sub-Standard',
            [SELECT NPA_Category__c FROM Loan_Account__c WHERE Id = :overdue.Id].NPA_Category__c);
        System.assertEquals('Standard',
            [SELECT NPA_Category__c FROM Loan_Account__c WHERE Id = :clean.Id].NPA_Category__c);
    }

      @IsTest
    static void reminderBatchRunsWithoutError() {
        Customer__c c = new Customer__c(
            Name = 'Reminder Cust', PAN_Number__c = 'ABCDE1234F',
            Email__c = 'reminder@example.com', Phone__c = '9999999999');
        insert c;

        Loan_Application__c app = new Loan_Application__c(
            Customer__c = c.Id, Amount__c = 100000,
            Type__c = 'Personal Loan', Status__c = 'Draft');
        insert app;

        Loan_Account__c la = new Loan_Account__c(
            Name = 'Reminder Loan', Outstanding__c = 100000, Loan_Application__c = app.Id);
        insert la;

        insert new EMI_Schedule__c(
            Loan_Account__c = la.Id, Amount__c = 5000, Principal__c = 4000,
            Interest__c = 1000, Due_Date__c = Date.today().addDays(3),
            Status__c = 'Upcoming');

        Test.startTest();
        Id jobId = Database.executeBatch(new EMIReminderBatch(), 200);
        Test.stopTest();

        AsyncApexJob job = [SELECT Status, ExtendedStatus FROM AsyncApexJob WHERE Id = :jobId];
        System.assertEquals('Completed', job.Status, 'Batch failed: ' + job.ExtendedStatus);
    }
    @IsTest
    static void schedulersAreRegistered() {
        Test.startTest();
        String npaJob = System.schedule('Test NPA Job', '0 0 1 28 * ?', new NPAScheduler());
        String reminderJob = System.schedule('Test Reminder Job', '0 0 8 * * ?', new ReminderScheduler());
        Test.stopTest();

        System.assertEquals(2,
            [SELECT COUNT() FROM CronTrigger WHERE Id IN :new List<Id>{ npaJob, reminderJob }]);
    }
}