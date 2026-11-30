@IsTest
private class CBSIntegrationTest {

    private class CBSMock implements WebServiceMock {
        public void doInvoke(Object stub, Object request, Map<String, Object> response,
                String endpoint, String soapAction, String requestName,
                String responseNS, String responseName, String responseType) {

            CBSWsdl.getAccountSummaryResponse_element r = new CBSWsdl.getAccountSummaryResponse_element();
            r.balance = 25000.50;
            r.transactions = new List<CBSWsdl.TxnInfo>();
            for (Integer i = 1; i <= 4; i++) {
                CBSWsdl.TxnInfo t = new CBSWsdl.TxnInfo();
                t.txnDate = '2026-11-0' + i;
                t.amount = 1000 * i;
                t.narration = 'Txn ' + i;
                r.transactions.add(t);
            }
            response.put('response_x', r);
        }
    }

    @IsTest
    static void fetchSnapshotReturnsBalanceAndLastThree() {
        Test.setMock(WebServiceMock.class, new CBSMock());
        Test.startTest();
        CBSIntegration.AccountSnapshot snap = CBSIntegration.fetchSnapshot('ACC123');
        Test.stopTest();

        System.assertEquals(25000.50, snap.balance);
        System.assertEquals(3, snap.lastTransactions.size());
    }

    @IsTest
    static void syncBalanceAsyncUpdatesLoanAccount() {
        Loan_Account__c la = new Loan_Account__c(Name = 'CBS Loan', Outstanding__c = 100000);
        insert la;

        Test.setMock(WebServiceMock.class, new CBSMock());
        Test.startTest();
        CBSIntegration.syncBalanceAsync(la.Id, 'ACC123');
        Test.stopTest();

        Loan_Account__c result = [SELECT CBS_Balance__c, CBS_Last_Transactions__c
                                  FROM Loan_Account__c WHERE Id = :la.Id];
        System.assertEquals(25000.50, result.CBS_Balance__c);
        System.assert(result.CBS_Last_Transactions__c.contains('Txn 1'));
    }
}