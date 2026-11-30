@IsTest
private class SecurityTest {

    // ---------- helpers ----------

    private static User createUser(String alias, String profileName, String roleName) {
        Profile p = [SELECT Id FROM Profile WHERE Name = :profileName LIMIT 1];
        UserRole r = [SELECT Id FROM UserRole WHERE Name = :roleName LIMIT 1];
        String uniq = String.valueOf(System.currentTimeMillis()) + alias;
        User u = new User(
            LastName = alias, Alias = alias,
            Email = alias + '@example.com',
            Username = alias + uniq + '@novabanque.test',
            ProfileId = p.Id, UserRoleId = r.Id,
            TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US');
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert u;
        }
        return u;
    }

    private static Set<Id> visibleCustomers(List<Id> ids) {
        return new Map<Id, Customer__c>(
            [SELECT Id FROM Customer__c WHERE Id IN :ids WITH USER_MODE]).keySet();
    }

    private static Set<Id> visibleLoans(List<Id> ids) {
        return new Map<Id, Loan_Account__c>(
            [SELECT Id FROM Loan_Account__c WHERE Id IN :ids WITH USER_MODE]).keySet();
    }

    // ---------- field-level security ----------

    @IsTest
    static void rmCannotReadPAN() {
        User rm = createUser('rmtest', 'Relationship_Manager', 'Relationship Manager');
        System.runAs(rm) {
            System.assertEquals(false,
                Schema.sObjectType.Customer__c.fields.PAN_Number__c.isAccessible(),
                'RM must not see PAN.');
        }
    }

    @IsTest
    static void kycViewerCanReadPAN() {
        User officer = createUser('kyctest', 'Relationship_Manager', 'Relationship Manager');
        PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'KYC_Viewer' LIMIT 1];
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert new PermissionSetAssignment(AssigneeId = officer.Id, PermissionSetId = ps.Id);
        }
        System.runAs(officer) {
            System.assertEquals(true,
                Schema.sObjectType.Customer__c.fields.PAN_Number__c.isAccessible(),
                'KYC_Viewer must grant PAN access.');
        }
    }

    // ---------- Private OWD ----------

    @IsTest
    static void rmSeesOwnCustomerButNotOthers() {
        User rm = createUser('rmown', 'Relationship_Manager', 'Relationship Manager');

        Customer__c mine = new Customer__c(
            Name = 'RM Own', PAN_Number__c = 'ABCDE1234F',
            Branch_City__c = 'Nowhere', OwnerId = rm.Id);
        Customer__c others = new Customer__c(
            Name = 'Admin Owned', PAN_Number__c = 'ABCDE1234G',
            Branch_City__c = 'Nowhere');
        insert new List<Customer__c>{ mine, others };

        System.runAs(rm) {
            Set<Id> visible = visibleCustomers(new List<Id>{ mine.Id, others.Id });
            System.assert(visible.contains(mine.Id), 'RM should see own customer.');
            System.assert(!visible.contains(others.Id),
                'RM must not see a customer owned by someone else (Private OWD).');
        }
    }

    // ---------- manual sharing ----------

    @IsTest
    static void agentSeesLoanOnlyWhenShared() {
        User agent = createUser('agtshr', 'Collection_Agent', 'Collection Agent');

        Loan_Account__c shared = new Loan_Account__c(
            Name = 'Shared Loan', Outstanding__c = 1000, City__c = 'Nowhere');
        Loan_Account__c notShared = new Loan_Account__c(
            Name = 'Private Loan', Outstanding__c = 1000, City__c = 'Nowhere');
        insert new List<Loan_Account__c>{ shared, notShared };

        insert new Loan_Account__Share(
            ParentId = shared.Id, UserOrGroupId = agent.Id,
            AccessLevel = 'Read',
            RowCause = Schema.Loan_Account__Share.RowCause.Manual);

        System.runAs(agent) {
            Set<Id> visible = visibleLoans(new List<Id>{ shared.Id, notShared.Id });
            System.assert(visible.contains(shared.Id),
                'Agent should see a loan shared with them.');
            System.assert(!visible.contains(notShared.Id),
                'Agent must not see an unshared loan (Private OWD).');
        }
    }

      @IsTest
    static void rmSeesCustomerOnlyWhenShared() {
        User rm = createUser('rmshr', 'Relationship_Manager', 'Relationship Manager');
        Customer__c shared = new Customer__c(Name = 'Shared Cust', PAN_Number__c = 'ABCDE1234F', Branch_City__c = 'Nowhere');
        Customer__c notShared = new Customer__c(Name = 'Private Cust', PAN_Number__c = 'ABCDE1234G', Branch_City__c = 'Nowhere');
        insert new List<Customer__c>{ shared, notShared };
        insert new Customer__Share(ParentId = shared.Id, UserOrGroupId = rm.Id, AccessLevel = 'Read', RowCause = Schema.Customer__Share.RowCause.Manual);
        System.runAs(rm) {
            Set<Id> visible = visibleCustomers(new List<Id>{ shared.Id, notShared.Id });
            System.assert(visible.contains(shared.Id), 'RM should see a customer shared with them.');
            System.assert(!visible.contains(notShared.Id), 'RM must not see an unshared customer.');
        }
    }
}