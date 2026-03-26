# Testing Fundamentals

## Table of Contents
- [Overview](#overview)
- [Test Class Structure](#test-class-structure)
- [Test Data Factory](#test-data-factory)
- [Assertions](#assertions)
- [Testing Triggers](#testing-triggers)
- [Testing Service Classes](#testing-service-classes)
- [Testing HTTP Callouts](#testing-http-callouts)
- [Testing Asynchronous Apex](#testing-asynchronous-apex)
- [Testing with Different Users](#testing-with-different-users)
- [Best Practices](#best-practices)
- [Common Pitfalls](#common-pitfalls)

---

## Overview

Salesforce requires a minimum of **75% Apex code coverage** across the entire org to deploy to production. However, coverage alone is meaningless without **assertions** — meaningful tests verify behavior, not just execute lines.

### Testing Rules
- Every test class must be annotated with `@isTest`
- Test methods must be `static void` with `@isTest` annotation or `testMethod` keyword
- Tests run in their own transaction and are rolled back after execution
- Tests cannot see org data by default — create your own test data
- `Test.startTest()` and `Test.stopTest()` reset governor limits for the tested code

## Test Class Structure

```apex
@isTest
private class AccountServiceTest {
    
    @TestSetup
    static void makeData() {
        // Create shared test data once — visible to all test methods
        Account acc = new Account(Name = 'Test Account', Industry = 'Technology');
        insert acc;
        
        List<Contact> contacts = new List<Contact>();
        for (Integer i = 0; i < 5; i++) {
            contacts.add(new Contact(
                FirstName = 'Test',
                LastName = 'Contact ' + i,
                AccountId = acc.Id,
                Email = 'test' + i + '@example.com'
            ));
        }
        insert contacts;
    }
    
    @isTest
    static void testPositiveScenario() {
        // GIVEN: Retrieve test data
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        // WHEN: Execute the tested behavior
        Test.startTest();
        List<Contact> result = AccountService.getActiveContacts(acc.Id);
        Test.stopTest();
        
        // THEN: Assert expected behavior
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(5, result.size(), 'Should return 5 contacts');
    }
    
    @isTest
    static void testNegativeScenario() {
        // GIVEN: Invalid input
        Id fakeId = '001000000000000AAA';
        
        // WHEN/THEN: Expect an exception
        Test.startTest();
        try {
            AccountService.getActiveContacts(fakeId);
            System.assert(false, 'Expected an exception to be thrown');
        } catch (AccountService.ServiceException e) {
            System.assert(e.getMessage().contains('not found'),
                'Exception message should mention record not found');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testBulkScenario() {
        // GIVEN: Create 200 accounts (trigger batch size)
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < 200; i++) {
            accounts.add(new Account(Name = 'Bulk Test ' + i));
        }
        
        // WHEN: Bulk insert (fires trigger)
        Test.startTest();
        insert accounts;
        Test.stopTest();
        
        // THEN: Verify trigger processed all records correctly
        List<Account> result = [SELECT Id, Status__c FROM Account WHERE Name LIKE 'Bulk Test%'];
        System.assertEquals(200, result.size(), 'All 200 accounts should be created');
        for (Account acc : result) {
            System.assertEquals('New', acc.Status__c, 'Default status should be New');
        }
    }
}
```

## Test Data Factory

Centralize test data creation in a factory class:

```apex
@isTest
public class TestDataFactory {
    
    public static Account createAccount(String name) {
        return createAccount(name, true);
    }
    
    public static Account createAccount(String name, Boolean doInsert) {
        Account acc = new Account(
            Name = name,
            Industry = 'Technology',
            BillingStreet = '123 Main St',
            BillingCity = 'San Francisco',
            BillingState = 'CA',
            BillingPostalCode = '94105',
            BillingCountry = 'US'
        );
        if (doInsert) insert acc;
        return acc;
    }
    
    public static List<Account> createAccounts(Integer count) {
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < count; i++) {
            accounts.add(createAccount('Test Account ' + i, false));
        }
        insert accounts;
        return accounts;
    }
    
    public static Contact createContact(Id accountId, String lastName) {
        return createContact(accountId, lastName, true);
    }
    
    public static Contact createContact(Id accountId, String lastName, Boolean doInsert) {
        Contact con = new Contact(
            FirstName = 'Test',
            LastName = lastName,
            AccountId = accountId,
            Email = lastName.toLowerCase().replaceAll(' ', '') + '@example.com',
            Phone = '555-0100'
        );
        if (doInsert) insert con;
        return con;
    }
    
    public static List<Contact> createContacts(Id accountId, Integer count) {
        List<Contact> contacts = new List<Contact>();
        for (Integer i = 0; i < count; i++) {
            contacts.add(createContact(accountId, 'Contact ' + i, false));
        }
        insert contacts;
        return contacts;
    }
    
    public static Opportunity createOpportunity(Id accountId, String name, String stage, Decimal amount) {
        Opportunity opp = new Opportunity(
            Name = name,
            AccountId = accountId,
            StageName = stage,
            Amount = amount,
            CloseDate = Date.today().addDays(30)
        );
        insert opp;
        return opp;
    }
    
    public static User createTestUser(String profileName) {
        Profile p = [SELECT Id FROM Profile WHERE Name = :profileName LIMIT 1];
        String uniqueness = String.valueOf(DateTime.now().getTime());
        
        User u = new User(
            FirstName = 'Test',
            LastName = 'User ' + uniqueness,
            Email = 'testuser' + uniqueness + '@example.com',
            Username = 'testuser' + uniqueness + '@example.com.test',
            Alias = 'tu' + uniqueness.right(5),
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert u;
        return u;
    }
}
```

## Assertions

### Available Assert Methods

```apex
// Basic assertion
System.assert(condition, 'Failure message');

// Equality assertions
System.assertEquals(expected, actual, 'Values should match');
System.assertNotEquals(unexpected, actual, 'Values should differ');

// Assert class (API v59.0+ — recommended)
Assert.areEqual(expected, actual, 'Values should match');
Assert.areNotEqual(unexpected, actual, 'Values should differ');
Assert.isTrue(condition, 'Should be true');
Assert.isFalse(condition, 'Should be false');
Assert.isNull(value, 'Should be null');
Assert.isNotNull(value, 'Should not be null');
Assert.isInstanceOfType(obj, ExpectedType.class, 'Should be correct type');
Assert.fail('This line should not be reached');
```

### Assertion Best Practices

```apex
// ❌ BAD: No assertions (test covers code but proves nothing)
@isTest
static void testCreateAccount() {
    Account acc = new Account(Name = 'Test');
    insert acc; // That's it? What are you testing?
}

// ❌ BAD: Trivial assertion
@isTest
static void testCreateAccount() {
    Account acc = new Account(Name = 'Test');
    insert acc;
    System.assertNotEquals(null, acc.Id); // Just tests platform DML
}

// ✅ GOOD: Meaningful assertions that verify business logic
@isTest
static void testCreateAccountSetsDefaultStatus() {
    Account acc = new Account(Name = 'Test');
    
    Test.startTest();
    insert acc;
    Test.stopTest();
    
    Account result = [SELECT Id, Status__c, Rating FROM Account WHERE Id = :acc.Id];
    System.assertEquals('New', result.Status__c, 
        'Trigger should set default status to New for new accounts');
    System.assertEquals('Warm', result.Rating,
        'Trigger should set default rating to Warm');
}
```

## Testing Triggers

```apex
@isTest
private class AccountTriggerTest {
    
    @isTest
    static void testBeforeInsertSetsDefaults() {
        // Test that the before-insert trigger sets default field values
        Account acc = new Account(Name = 'Test Account');
        // Do NOT set Industry — trigger should default it
        
        Test.startTest();
        insert acc;
        Test.stopTest();
        
        Account result = [SELECT Industry FROM Account WHERE Id = :acc.Id];
        System.assertEquals('Other', result.Industry, 
            'Trigger should default Industry to Other when blank');
    }
    
    @isTest
    static void testAfterUpdateSyncsContacts() {
        // Setup
        Account acc = TestDataFactory.createAccount('Original Name');
        TestDataFactory.createContacts(acc.Id, 5);
        
        // Change account name
        Test.startTest();
        acc.Name = 'Updated Name';
        update acc;
        Test.stopTest();
        
        // Verify contacts were updated
        List<Contact> contacts = [
            SELECT Description FROM Contact WHERE AccountId = :acc.Id
        ];
        for (Contact c : contacts) {
            System.assert(c.Description.contains('Updated Name'),
                'Contact description should reflect new account name');
        }
    }
    
    @isTest
    static void testBulkInsert() {
        // Test with trigger batch size (200)
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < 200; i++) {
            accounts.add(new Account(Name = 'Bulk ' + i));
        }
        
        Test.startTest();
        insert accounts; // Should not hit any governor limits
        Test.stopTest();
        
        Integer count = [SELECT COUNT() FROM Account WHERE Name LIKE 'Bulk %'];
        System.assertEquals(200, count, 'All 200 accounts should be inserted');
    }
    
    @isTest
    static void testValidationRuleEnforcedByTrigger() {
        Account acc = new Account(Name = 'Test', Type = 'Customer');
        // BillingStreet is required for Customer type (per trigger)
        
        Test.startTest();
        try {
            insert acc;
            System.assert(false, 'Expected DmlException for missing billing street');
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('Billing street is required'),
                'Error message should mention billing street');
        }
        Test.stopTest();
    }
}
```

## Testing Service Classes

```apex
@isTest
private class AccountServiceTest {
    
    @TestSetup
    static void makeData() {
        Account acc = TestDataFactory.createAccount('Service Test Account');
        TestDataFactory.createContacts(acc.Id, 10);
        TestDataFactory.createOpportunity(acc.Id, 'Test Opp', 'Closed Won', 50000);
    }
    
    @isTest
    static void testGetAccountSummary() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        Test.startTest();
        AccountService.AccountSummary summary = AccountService.getAccountSummary(acc.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, summary, 'Summary should not be null');
        System.assertEquals('Service Test Account', summary.accountName);
        System.assertEquals(10, summary.contactCount);
        System.assertEquals(50000, summary.totalRevenue);
    }
    
    @isTest
    static void testGetAccountSummaryInvalidId() {
        Test.startTest();
        try {
            AccountService.getAccountSummary(null);
            System.assert(false, 'Should throw exception for null Id');
        } catch (IllegalArgumentException e) {
            System.assertEquals('Account ID is required', e.getMessage());
        }
        Test.stopTest();
    }
}
```

## Testing HTTP Callouts

### Mock Class

```apex
@isTest
public class ExternalServiceMock implements HttpCalloutMock {
    
    private Integer statusCode;
    private String responseBody;
    
    public ExternalServiceMock(Integer statusCode, String responseBody) {
        this.statusCode = statusCode;
        this.responseBody = responseBody;
    }
    
    public HttpResponse respond(HttpRequest req) {
        HttpResponse res = new HttpResponse();
        res.setStatusCode(this.statusCode);
        res.setBody(this.responseBody);
        res.setHeader('Content-Type', 'application/json');
        return res;
    }
}
```

### Test with Mock

```apex
@isTest
private class ExternalServiceTest {
    
    @isTest
    static void testSuccessCallout() {
        // Setup mock
        String mockResponse = '{"status":"success","orderId":"ORD-12345"}';
        Test.setMock(HttpCalloutMock.class, new ExternalServiceMock(200, mockResponse));
        
        Test.startTest();
        ExternalService.OrderResponse result = ExternalService.createOrder('ACC-001', 5000);
        Test.stopTest();
        
        System.assertEquals('success', result.status);
        System.assertEquals('ORD-12345', result.orderId);
    }
    
    @isTest
    static void testFailedCallout() {
        String mockResponse = '{"error":"Service unavailable"}';
        Test.setMock(HttpCalloutMock.class, new ExternalServiceMock(503, mockResponse));
        
        Test.startTest();
        try {
            ExternalService.createOrder('ACC-001', 5000);
            System.assert(false, 'Should throw IntegrationException on 503');
        } catch (ExternalService.IntegrationException e) {
            System.assert(e.getMessage().contains('503'), 
                'Exception should contain status code');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testCalloutTimeout() {
        Test.setMock(HttpCalloutMock.class, new ExternalServiceMock(200, ''));
        // Note: You cannot truly simulate a timeout with mocks.
        // Test timeout handling logic independently.
    }
}
```

### Multi-Request Mock

```apex
@isTest
public class MultiCalloutMock implements HttpCalloutMock {
    private Map<String, HttpResponse> responses = new Map<String, HttpResponse>();
    
    public void addResponse(String endpoint, Integer statusCode, String body) {
        HttpResponse res = new HttpResponse();
        res.setStatusCode(statusCode);
        res.setBody(body);
        responses.put(endpoint, res);
    }
    
    public HttpResponse respond(HttpRequest req) {
        String endpoint = req.getEndpoint();
        for (String key : responses.keySet()) {
            if (endpoint.contains(key)) {
                return responses.get(key);
            }
        }
        HttpResponse defaultRes = new HttpResponse();
        defaultRes.setStatusCode(404);
        defaultRes.setBody('Mock not found for: ' + endpoint);
        return defaultRes;
    }
}
```

## Testing Asynchronous Apex

### @future

```apex
@isTest
static void testFutureMethod() {
    Account acc = TestDataFactory.createAccount('Future Test');
    
    Test.startTest();
    MyService.processAccountAsync(acc.Id); // @future method
    Test.stopTest(); // Forces async to complete
    
    // Verify the future method's work
    Account result = [SELECT Status__c FROM Account WHERE Id = :acc.Id];
    System.assertEquals('Processed', result.Status__c);
}
```

### Queueable

```apex
@isTest
static void testQueueableJob() {
    List<Id> orderIds = new List<Id>();
    for (Order o : TestDataFactory.createOrders(5)) {
        orderIds.add(o.Id);
    }
    
    Test.startTest();
    System.enqueueJob(new OrderProcessingJob(orderIds));
    Test.stopTest(); // Executes the queueable synchronously
    
    List<Order> results = [SELECT Status FROM Order WHERE Id IN :orderIds];
    for (Order o : results) {
        System.assertEquals('Activated', o.Status);
    }
}
```

### Batch Apex

```apex
@isTest
static void testBatchJob() {
    TestDataFactory.createAccounts(250); // More than one batch
    
    Test.startTest();
    Database.executeBatch(new AccountCleanupBatch(), 200);
    Test.stopTest(); // Executes all batches synchronously
    
    List<Account> results = [SELECT Status__c FROM Account];
    for (Account acc : results) {
        System.assertEquals('Processed', acc.Status__c);
    }
}
```

## Testing with Different Users

```apex
@isTest
static void testStandardUserAccess() {
    User standardUser = TestDataFactory.createTestUser('Standard User');
    Account acc = TestDataFactory.createAccount('Access Test');
    
    System.runAs(standardUser) {
        Test.startTest();
        
        // Test that standard user can read the account
        List<Account> visible = [SELECT Id FROM Account WHERE Id = :acc.Id];
        System.assertEquals(1, visible.size(), 'Standard user should see the account');
        
        // Test that standard user cannot delete
        try {
            delete acc;
            System.assert(false, 'Standard user should not be able to delete');
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('INSUFFICIENT_ACCESS'),
                'Should get insufficient access error');
        }
        
        Test.stopTest();
    }
}
```

## Best Practices

| Practice | Why |
|---|---|
| **Every test must assert** | Coverage without assertions is meaningless |
| **Use `@TestSetup`** | Create data once, runs faster |
| **Use `Test.startTest()/stopTest()`** | Reset governor limits, execute async |
| **Test positive, negative, and bulk** | Cover all scenarios |
| **Never use `SeeAllData=true`** | Tests should be self-contained |
| **Never hardcode record IDs** | IDs differ across orgs |
| **Use TestDataFactory** | Centralized, consistent test data |
| **Test as non-admin users** | Verify security enforcement |
| **Name tests descriptively** | `testCreateAccountSetsDefaultStatus` not `test1` |
| **Aim for 90%+ coverage** | 75% minimum is too low for quality |

## Common Pitfalls

| Pitfall | Impact | Fix |
|---|---|---|
| No assertions | Tests prove nothing | Add `System.assertEquals()` |
| `SeeAllData=true` | Non-deterministic, fails in clean orgs | Create test data |
| Hard-coded IDs | Fail in sandboxes | Query or create records |
| Not testing bulk | Works for 1 record, fails for 200 | Test with 200+ records |
| Not using `Test.startTest()` | Setup DML counts against limits | Always wrap tested action |
| Testing framework code (not logic) | 100% coverage but no value | Focus assertions on business logic |
| Shared mutable state | Tests interfere with each other | Each test should be independent |

---

## Further Reading

- [Apex Testing Best Practices](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_testing_best_practices.htm)
- [Testing HTTP Callouts](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_classes_restful_http_testing.htm)
- [Trailhead: Apex Testing](https://trailhead.salesforce.com/content/learn/modules/apex_testing)
