public inherited sharing class EMIScheduleRecordService {
    public static List<EMI_Schedule__c> buildSchedule(Id loanAccountId, Decimal loanAmount,
            Decimal annualInterestRate, Integer tenureMonths, Date firstDueDate) {
        List<EMI_Schedule__c> records = new List<EMI_Schedule__c>();
        for (EMIScheduleGenerator.EMIRow row : EMIScheduleGenerator.generate(loanAmount, annualInterestRate, tenureMonths)) {
            records.add(new EMI_Schedule__c(
                Loan_Account__c = loanAccountId, Amount__c = row.emi,
                Principal__c = row.principal, Interest__c = row.interest,
                Due_Date__c = firstDueDate.addMonths(row.monthNumber - 1),
                Status__c = 'Upcoming'));
        }
        return records;
    }
    public static void createSchedule(Id loanAccountId, Decimal loanAmount,
            Decimal annualInterestRate, Integer tenureMonths, Date firstDueDate) {
        insertRecords(buildSchedule(loanAccountId, loanAmount, annualInterestRate, tenureMonths, firstDueDate));
    }
    public static void insertRecords(List<EMI_Schedule__c> records) {
        if (records.isEmpty() || !Schema.sObjectType.EMI_Schedule__c.isCreateable()) return;
        insert Security.stripInaccessible(AccessType.CREATABLE, records).getRecords();
    }
}