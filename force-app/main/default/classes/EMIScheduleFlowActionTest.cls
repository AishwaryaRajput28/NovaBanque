@IsTest
private class EMIScheduleFlowActionTest {

    @IsTest
    static void testGenerateEMI() {
        Loan_Account__c loanAccount = new Loan_Account__c(
            Name = 'Flow Test Loan', Outstanding__c = 120000);
        insert loanAccount;

        EMIScheduleFlowAction.Request req = new EMIScheduleFlowAction.Request();
        req.loanAccountId = loanAccount.Id;
        req.loanAmount = 120000;
        req.annualInterestRate = 12;
        req.tenureMonths = 6;
        req.firstDueDate = Date.newInstance(2027, 1, 1);

        Test.startTest();
        EMIScheduleFlowAction.generateEMI(
            new List<EMIScheduleFlowAction.Request>{ req });
        Test.stopTest();

        System.assertEquals(6, [SELECT COUNT() FROM EMI_Schedule__c
                                WHERE Loan_Account__c = :loanAccount.Id]);
    }
}