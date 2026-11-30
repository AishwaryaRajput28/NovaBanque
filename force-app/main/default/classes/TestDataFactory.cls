@IsTest
public class TestDataFactory {

    private static Integer panCounter = 1000;

    public static Customer__c createCustomer(Boolean doInsert) {
        // Unique, valid-format PAN each time: 5 letters, 4 digits, 1 letter
        Customer__c c = new Customer__c(
            Name = 'Test Customer ' + panCounter,
            PAN_Number__c = 'ABCDE' + String.valueOf(panCounter) + 'F',
            Email__c = 'customer' + panCounter + '@example.com',
            Phone__c = '9999999999');
        panCounter++;
        if (doInsert) insert c;
        return c;
    }

    public static Loan_Application__c createLoanApplication(Id customerId, Decimal amount, Boolean doInsert) {
        Loan_Application__c app = new Loan_Application__c(
            Customer__c = customerId, Amount__c = amount,
            Type__c = 'Personal Loan', Status__c = 'Draft');
        if (doInsert) insert app;
        return app;
    }

    public static Loan_Account__c createLoanAccount(Id applicationId, Boolean doInsert) {
        Loan_Account__c la = new Loan_Account__c(
            Name = 'Test Loan Account ' + panCounter, Outstanding__c = 100000,
            Loan_Application__c = applicationId);
        panCounter++;
        if (doInsert) insert la;
        return la;
    }

    public static List<EMI_Schedule__c> createEMISchedule(Id loanAccountId, Integer count, Integer daysOverdue) {
        List<EMI_Schedule__c> emis = new List<EMI_Schedule__c>();
        for (Integer i = 0; i < count; i++) {
            emis.add(new EMI_Schedule__c(
                Loan_Account__c = loanAccountId, Amount__c = 10000,
                Principal__c = 9000, Interest__c = 1000,
                Due_Date__c = Date.today().addDays(-daysOverdue).addMonths(i),
                Status__c = 'Upcoming'));
        }
        insert emis;
        return emis;
    }

    public static Payment__c createPayment(Id emiScheduleId, Decimal amount) {
        Payment__c p = new Payment__c(
            EMI_Schedule__c = emiScheduleId, Paid_Amount__c = amount,
            Payment_Date__c = Date.today(), Mode__c = 'UPI',
            Reference__c = 'REF' + panCounter);
        panCounter++;
        insert p;
        return p;
    }
}