public with sharing class CBSIntegration {

    public class AccountSnapshot {
        @AuraEnabled public Decimal balance;
        @AuraEnabled public List<String> lastTransactions = new List<String>();
    }

    public static AccountSnapshot fetchSnapshot(String cbsAccountNumber) {
        CBSWsdl.CBSPort port = new CBSWsdl.CBSPort();
        port.timeout_x = 60000;
        CBSWsdl.getAccountSummaryResponse_element resp = port.getAccountSummary(cbsAccountNumber);

        AccountSnapshot snap = new AccountSnapshot();
        snap.balance = resp.balance;
        if (resp.transactions != null) {
            Integer count = 0;
            for (CBSWsdl.TxnInfo t : resp.transactions) {
                if (count >= 3) break;
                snap.lastTransactions.add(t.txnDate + ' | ' + t.amount + ' | ' + t.narration);
                count++;
            }
        }
        return snap;
    }

    @future(callout=true)
    public static void syncBalanceAsync(Id loanAccountId, String cbsAccountNumber) {
        try {
            AccountSnapshot snap = fetchSnapshot(cbsAccountNumber);
            Loan_Account__c la = new Loan_Account__c(
                Id = loanAccountId,
                CBS_Balance__c = snap.balance,
                CBS_Last_Transactions__c = String.join(snap.lastTransactions, '\n'));
            if (Schema.sObjectType.Loan_Account__c.isUpdateable()) {
                update Security.stripInaccessible(AccessType.UPDATABLE,
                    new List<Loan_Account__c>{ la }).getRecords();
            }
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'CBS sync failed: ' + e.getMessage());
        }
    }
}