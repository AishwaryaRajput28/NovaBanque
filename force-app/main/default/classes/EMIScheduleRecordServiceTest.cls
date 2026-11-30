@IsTest
private class EMIScheduleRecordServiceTest {

    @IsTest
    static void testCreateSchedule() {
        Loan_Account__c loanAccount = new Loan_Account__c(
            Name = 'Test Loan Account',
            Outstanding__c = 500000
        );
        insert loanAccount;

        Test.startTest();
        EMIScheduleRecordService.createSchedule(
            loanAccount.Id, 500000, 10, 12, Date.newInstance(2027, 1, 1));
        Test.stopTest();

        List<EMI_Schedule__c> schedules = [
            SELECT Amount__c, Due_Date__c, Loan_Account__c, Status__c
            FROM EMI_Schedule__c
            WHERE Loan_Account__c = :loanAccount.Id
            ORDER BY Due_Date__c
        ];
        System.assertEquals(12, schedules.size());
        System.assertEquals(Date.newInstance(2027, 1, 1), schedules[0].Due_Date__c);
        System.assertEquals(Date.newInstance(2027, 12, 1), schedules[11].Due_Date__c);
        System.assertEquals(loanAccount.Id, schedules[0].Loan_Account__c);
        System.assertEquals('Upcoming', schedules[0].Status__c);
    }
}