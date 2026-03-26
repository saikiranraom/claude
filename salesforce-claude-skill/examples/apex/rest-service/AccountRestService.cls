/**
 * AccountRestService - Custom REST API for Account operations.
 * 
 * Endpoints:
 *   GET    /services/apexrest/api/accounts/{externalId}
 *   POST   /services/apexrest/api/accounts
 *   PATCH  /services/apexrest/api/accounts/{externalId}
 */
@RestResource(urlMapping='/api/accounts/*')
global with sharing class AccountRestService {

    @HttpGet
    global static AccountDTO getAccount() {
        String externalId = extractExternalId();

        if (String.isBlank(externalId)) {
            setStatus(400);
            return new AccountDTO('error', 'External ID is required in URL path');
        }

        List<Account> accounts = [
            SELECT Id, Name, Industry, Phone, Website, BillingCity, 
                   BillingState, BillingCountry, External_Id__c
            FROM Account
            WHERE External_Id__c = :externalId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        if (accounts.isEmpty()) {
            setStatus(404);
            return new AccountDTO('error', 'Account not found');
        }

        return AccountDTO.fromAccount(accounts[0]);
    }

    @HttpPost
    global static AccountDTO createAccount() {
        RestRequest req = RestContext.request;
        Map<String, Object> body = parseBody(req);

        if (body == null || !body.containsKey('name')) {
            setStatus(400);
            return new AccountDTO('error', 'Request body must include "name"');
        }

        Account acc = new Account();
        acc.Name = (String) body.get('name');
        acc.Industry = (String) body.get('industry');
        acc.Phone = (String) body.get('phone');
        acc.Website = (String) body.get('website');
        acc.External_Id__c = (String) body.get('externalId');

        try {
            insert acc;
            setStatus(201);
            AccountDTO dto = new AccountDTO('success', 'Account created');
            dto.salesforceId = acc.Id;
            return dto;
        } catch (DmlException e) {
            setStatus(400);
            return new AccountDTO('error', e.getDmlMessage(0));
        }
    }

    @HttpPatch
    global static AccountDTO updateAccount() {
        String externalId = extractExternalId();

        if (String.isBlank(externalId)) {
            setStatus(400);
            return new AccountDTO('error', 'External ID is required in URL path');
        }

        List<Account> accounts = [
            SELECT Id FROM Account
            WHERE External_Id__c = :externalId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        if (accounts.isEmpty()) {
            setStatus(404);
            return new AccountDTO('error', 'Account not found');
        }

        Map<String, Object> body = parseBody(RestContext.request);
        Account acc = accounts[0];

        if (body.containsKey('name')) acc.Name = (String) body.get('name');
        if (body.containsKey('industry')) acc.Industry = (String) body.get('industry');
        if (body.containsKey('phone')) acc.Phone = (String) body.get('phone');
        if (body.containsKey('website')) acc.Website = (String) body.get('website');

        try {
            update acc;
            return new AccountDTO('success', 'Account updated');
        } catch (DmlException e) {
            setStatus(400);
            return new AccountDTO('error', e.getDmlMessage(0));
        }
    }

    // ------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------

    private static String extractExternalId() {
        String uri = RestContext.request.requestURI;
        return uri.substringAfterLast('/');
    }

    private static Map<String, Object> parseBody(RestRequest req) {
        if (req.requestBody == null) return new Map<String, Object>();
        return (Map<String, Object>) JSON.deserializeUntyped(req.requestBody.toString());
    }

    private static void setStatus(Integer code) {
        RestContext.response.statusCode = code;
    }

    // ------------------------------------------------------------------
    // DTO
    // ------------------------------------------------------------------

    global class AccountDTO {
        public String status;
        public String message;
        public Id salesforceId;
        public String externalId;
        public String name;
        public String industry;
        public String phone;
        public String website;

        public AccountDTO(String status, String message) {
            this.status = status;
            this.message = message;
        }

        public static AccountDTO fromAccount(Account acc) {
            AccountDTO dto = new AccountDTO('success', null);
            dto.salesforceId = acc.Id;
            dto.externalId = acc.External_Id__c;
            dto.name = acc.Name;
            dto.industry = acc.Industry;
            dto.phone = acc.Phone;
            dto.website = acc.Website;
            return dto;
        }
    }
}
