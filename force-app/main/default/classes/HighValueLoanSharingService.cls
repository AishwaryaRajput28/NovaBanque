public with sharing class HighValueLoanSharingService {

    private static final Decimal LOAN_LIMIT = 5000000;   // Rs. 50 lakh

    @TestVisible private static String creditHeadUsername = 'credithead14@gmail.com';

    public static void shareHighValueLoans(List<Loan_Application__c> loans) {
        Set<Id> customerIds = new Set<Id>();
        for (Loan_Application__c loan : loans) {
            if (loan.Amount__c != null && loan.Amount__c > LOAN_LIMIT && loan.Customer__c != null) {
                customerIds.add(loan.Customer__c);
            }
        }
        if (!customerIds.isEmpty()) {
            SystemAdminService.shareCustomersWithUser(customerIds, creditHeadUsername);
        }
    }
}