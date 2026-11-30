public with sharing class CollectionService {

    public static final Decimal PENALTY_RATE_ANNUAL = 24;   // % per year, simple interest

    public static Integer calculateDPD(Date dueDate) {
        if (dueDate == null || dueDate >= Date.today()) return 0;
        return dueDate.daysBetween(Date.today());
    }

    public static Decimal calculatePenalty(Decimal emiAmount, Integer dpd) {
        if (emiAmount == null || dpd == null || dpd <= 0) return 0;
        return (emiAmount * PENALTY_RATE_ANNUAL / 100 / 365 * dpd).setScale(2);
    }

    public static String bucket(Integer dpd) {
        if (dpd >= 90) return '90+';
        if (dpd >= 60) return '60';
        if (dpd >= 30) return '30';
        return '<30';
    }

    // Finds all unpaid EMIs past their due date and processes them
    public static void processAllOverdue() {
        List<EMI_Schedule__c> emis = [
    SELECT Id, Due_Date__c, Amount__c, Status__c, Loan_Account__c
    FROM EMI_Schedule__c
    WHERE Status__c != 'Paid' AND Due_Date__c < TODAY
    WITH USER_MODE
    LIMIT 5000];
        processOverdue(emis);
    }

    public static void processOverdue(List<EMI_Schedule__c> emis) {
        Map<Id, Decimal> overdueByLoan = new Map<Id, Decimal>();
        Map<Id, Integer> maxDpdByLoan  = new Map<Id, Integer>();
        List<EMI_Schedule__c> emiUpdates = new List<EMI_Schedule__c>();

        for (EMI_Schedule__c e : emis) {
            Integer dpd = calculateDPD(e.Due_Date__c);
            if (dpd <= 0 || e.Status__c == 'Paid') continue;

            emiUpdates.add(new EMI_Schedule__c(
                Id = e.Id, Status__c = 'Overdue',
                Penalty__c = calculatePenalty(e.Amount__c, dpd)));

            Decimal sum = overdueByLoan.containsKey(e.Loan_Account__c)
                ? overdueByLoan.get(e.Loan_Account__c) : 0;
            overdueByLoan.put(e.Loan_Account__c, sum + e.Amount__c);

            Integer prev = maxDpdByLoan.containsKey(e.Loan_Account__c)
                ? maxDpdByLoan.get(e.Loan_Account__c) : 0;
            maxDpdByLoan.put(e.Loan_Account__c, Math.max(prev, dpd));
        }
        if (overdueByLoan.isEmpty()) return;

        // One open case per loan account
        Map<Id, Collection_Case__c> existing = new Map<Id, Collection_Case__c>();
       for (Collection_Case__c c : [
        SELECT Id, Loan_Account__c FROM Collection_Case__c
        WHERE Loan_Account__c IN :overdueByLoan.keySet() AND Status__c != 'Closed'
        WITH USER_MODE]) {
    existing.put(c.Loan_Account__c, c);
}

        List<Collection_Case__c> toInsert = new List<Collection_Case__c>();
        List<Collection_Case__c> toUpdate = new List<Collection_Case__c>();
        List<Loan_Account__c> loanUpdates = new List<Loan_Account__c>();

        for (Id loanId : overdueByLoan.keySet()) {
            Integer dpd = maxDpdByLoan.get(loanId);
            String status = dpd >= 90 ? 'Escalated' : 'Open';

            if (existing.containsKey(loanId)) {
                toUpdate.add(new Collection_Case__c(
                    Id = existing.get(loanId).Id,
                    Overdue_Amount__c = overdueByLoan.get(loanId),
                    DPD__c = dpd, Bucket__c = bucket(dpd), Status__c = status));
            } else {
                toInsert.add(new Collection_Case__c(
                    Loan_Account__c = loanId,
                    Overdue_Amount__c = overdueByLoan.get(loanId),
                    DPD__c = dpd, Bucket__c = bucket(dpd), Status__c = status));
            }
            loanUpdates.add(new Loan_Account__c(
                Id = loanId, DPD__c = dpd, NPA_Category__c = NPAClassifier.classify(dpd)));
        }

        if (Schema.sObjectType.EMI_Schedule__c.isUpdateable() && !emiUpdates.isEmpty()) {
            update Security.stripInaccessible(AccessType.UPDATABLE, emiUpdates).getRecords();
        }
        if (Schema.sObjectType.Collection_Case__c.isCreateable() && !toInsert.isEmpty()) {
            insert Security.stripInaccessible(AccessType.CREATABLE, toInsert).getRecords();
        }
        if (Schema.sObjectType.Collection_Case__c.isUpdateable() && !toUpdate.isEmpty()) {
            update Security.stripInaccessible(AccessType.UPDATABLE, toUpdate).getRecords();
        }
        if (Schema.sObjectType.Loan_Account__c.isUpdateable() && !loanUpdates.isEmpty()) {
            update Security.stripInaccessible(AccessType.UPDATABLE, loanUpdates).getRecords();
        }
    }
}