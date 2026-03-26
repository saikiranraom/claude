@isTest
private class AccountRestServiceTest {

    @TestSetup
    static void makeData() {
        Account acc = new Account(
            Name = 'REST Test Account',
            Industry = 'Technology',
            Phone = '555-0100',
            External_Id__c = 'EXT-001'
        );
        insert acc;
    }

    // ----- GET Tests -----

    @isTest
    static void testGetAccountSuccess() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/accounts/EXT-001';
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        AccountRestService.AccountDTO result = AccountRestService.getAccount();
        Test.stopTest();

        System.assertEquals('success', result.status);
        System.assertEquals('REST Test Account', result.name);
        System.assertEquals('Technology', result.industry);
        System.assertEquals('EXT-001', result.externalId);
    }

    @isTest
    static void testGetAccountNotFound() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/accounts/NONEXISTENT';
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        AccountRestService.AccountDTO result = AccountRestService.getAccount();
        Test.stopTest();

        System.assertEquals('error', result.status);
        System.assertEquals(404, RestContext.response.statusCode);
    }

    // ----- POST Tests -----

    @isTest
    static void testCreateAccountSuccess() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/accounts';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(new Map<String, Object>{
            'name' => 'New API Account',
            'industry' => 'Finance',
            'externalId' => 'EXT-002'
        }));
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        AccountRestService.AccountDTO result = AccountRestService.createAccount();
        Test.stopTest();

        System.assertEquals('success', result.status);
        System.assertNotEquals(null, result.salesforceId);
        System.assertEquals(201, RestContext.response.statusCode);

        Account created = [SELECT Name, Industry, External_Id__c FROM Account WHERE Id = :result.salesforceId];
        System.assertEquals('New API Account', created.Name);
        System.assertEquals('Finance', created.Industry);
    }

    @isTest
    static void testCreateAccountMissingName() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/accounts';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('{"industry":"Finance"}');
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        AccountRestService.AccountDTO result = AccountRestService.createAccount();
        Test.stopTest();

        System.assertEquals('error', result.status);
        System.assertEquals(400, RestContext.response.statusCode);
    }

    // ----- PATCH Tests -----

    @isTest
    static void testUpdateAccountSuccess() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/accounts/EXT-001';
        req.httpMethod = 'PATCH';
        req.requestBody = Blob.valueOf('{"phone":"555-9999","industry":"Healthcare"}');
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        AccountRestService.AccountDTO result = AccountRestService.updateAccount();
        Test.stopTest();

        System.assertEquals('success', result.status);

        Account updated = [SELECT Phone, Industry FROM Account WHERE External_Id__c = 'EXT-001'];
        System.assertEquals('555-9999', updated.Phone);
        System.assertEquals('Healthcare', updated.Industry);
    }

    @isTest
    static void testUpdateAccountNotFound() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/accounts/NONEXISTENT';
        req.httpMethod = 'PATCH';
        req.requestBody = Blob.valueOf('{"phone":"555-0000"}');
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        AccountRestService.AccountDTO result = AccountRestService.updateAccount();
        Test.stopTest();

        System.assertEquals('error', result.status);
        System.assertEquals(404, RestContext.response.statusCode);
    }
}
