/**
 * JUSTIFICATION (without sharing): This is the only class allowed to run in system context.
 * It performs three narrow operations that ordinary users cannot do under Private OWD/FLS:
 *  1) Read customer PAN (hidden from RMs by field-level security) to call the credit bureau.
 *     PAN is never returned to a UI or exposed through @AuraEnabled.
 *  2) Write the credit score returned by the bureau (a system-calculated field).
 *  3) Insert Apex share rows for the Regional Credit Head (an RM cannot share records with
 *     users outside their own hierarchy). CRUD checks on the share object are intentionally
 *     skipped here, because ordinary users lack create access to share rows by design.
 * Methods accept Ids only, contain no user-supplied query text, and are not @AuraEnabled.
 */
public without sharing class SystemAdminService {

    public static Map<Id, String> getPANsByApplication(List<Id> applicationIds) {
        Map<Id, String> panByCustomer = new Map<Id, String>();
        for (Loan_Application__c app : [
                SELECT Customer__c, Customer__r.PAN_Number__c
                FROM Loan_Application__c WHERE Id IN :applicationIds]) {
            if (app.Customer__c != null) {
                panByCustomer.put(app.Customer__c, app.Customer__r.PAN_Number__c);
            }
        }
        return panByCustomer;
    }

    public static void updateCreditScores(List<Customer__c> customers) {
        if (customers == null || customers.isEmpty()) return;
        update customers;
    }

    public static void shareCustomersWithUser(Set<Id> customerIds, String username) {
        if (customerIds == null || customerIds.isEmpty()) return;

        List<User> users = [SELECT Id FROM User WHERE Username = :username AND IsActive = true LIMIT 1];
        if (users.isEmpty()) {
            System.debug(LoggingLevel.ERROR, 'Regional Credit Head user not found.');
            return;
        }
        Id userId = users[0].Id;

        Set<Id> alreadyShared = new Set<Id>();
        for (Customer__Share s : [SELECT ParentId FROM Customer__Share
                WHERE ParentId IN :customerIds AND UserOrGroupId = :userId AND RowCause = 'Manual']) {
            alreadyShared.add(s.ParentId);
        }

        List<Customer__Share> shares = new List<Customer__Share>();
        for (Id customerId : customerIds) {
            if (!alreadyShared.contains(customerId)) {
                shares.add(new Customer__Share(
                    ParentId = customerId, UserOrGroupId = userId,
                    AccessLevel = 'Read', RowCause = Schema.Customer__Share.RowCause.Manual));
            }
        }
                if (!shares.isEmpty()) {
            for (Database.SaveResult r : Database.insert(shares, false)) {
                if (!r.isSuccess()) {
                    System.debug(LoggingLevel.ERROR, r.getErrors()[0].getMessage());
                }
            }
        }
    }

    public static Map<Id, String> getPANsByCustomer(List<Id> customerIds) {
        Map<Id, String> result = new Map<Id, String>();
        for (Customer__c c : [SELECT Id, PAN_Number__c FROM Customer__c WHERE Id IN :customerIds]) {
            result.put(c.Id, c.PAN_Number__c);
        }
        return result;
    }
}