trigger LoanApplicationTrigger on Loan_Application__c (before insert, after insert, after update) {
    if (Trigger.isBefore && Trigger.isInsert) {
        LoanApplicationTriggerHandler.validateEligibility(Trigger.new);
    }
    if (Trigger.isAfter && Trigger.isInsert) {
        HighValueLoanSharingService.shareHighValueLoans(Trigger.new);
    }
    if (Trigger.isAfter && Trigger.isUpdate) {
        LoanApplicationTriggerHandler.handleCreditScore(Trigger.new, Trigger.oldMap);
        HighValueLoanSharingService.shareHighValueLoans(Trigger.new);
    }
}