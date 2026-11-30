public with sharing class EMIReminderBatch implements Database.Batchable<SObject> {

    public Database.QueryLocator start(Database.BatchableContext bc) {
        Date target = Date.today().addDays(3);
        return Database.getQueryLocator([
            SELECT Id, Amount__c, Due_Date__c,
                   Loan_Account__r.Loan_Application__r.Customer__r.Email__c,
                   Loan_Account__r.Loan_Application__r.Customer__r.Phone__c
            FROM EMI_Schedule__c
            WHERE Due_Date__c = :target AND Status__c = 'Upcoming']);
    }

    public void execute(Database.BatchableContext bc, List<EMI_Schedule__c> scope) {
        List<Messaging.SingleEmailMessage> mails = new List<Messaging.SingleEmailMessage>();
        for (EMI_Schedule__c emi : scope) {
            Customer__c cust = emi.Loan_Account__r.Loan_Application__r.Customer__r;
            if (cust == null || String.isBlank(cust.Email__c)) continue;

            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new List<String>{ cust.Email__c });
            mail.setSubject('EMI Due Reminder');
            mail.setPlainTextBody('Your EMI of Rs. ' + emi.Amount__c + ' is due on '
                + emi.Due_Date__c.format() + '. Please pay on time to avoid a penalty.');
            mails.add(mail);

            sendSms(cust.Phone__c,
                'EMI of Rs. ' + emi.Amount__c + ' due on ' + emi.Due_Date__c.format());
        }
        if (!mails.isEmpty()) {
            Messaging.sendEmail(mails, false);
        }
    }

    // SMS stub: replace the body with a real SMS gateway callout (needs a Named Credential)
    @TestVisible
    private static void sendSms(String phone, String text) {
        if (String.isNotBlank(phone)) {
            System.debug('SMS to ' + phone + ': ' + text);
        }
    }

    public void finish(Database.BatchableContext bc) {}
}