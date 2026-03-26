/**
 * ExternalServiceCallout - Demonstrates a REST API callout with proper
 * error handling, Named Credentials, and JSON deserialization.
 */
public with sharing class ExternalServiceCallout {

    private static final String NAMED_CRED = 'callout:External_Service';

    /**
     * Create an order in the external system.
     * @param accountExternalId  External ID of the customer
     * @param amount             Order amount
     * @return OrderResponse with orderId and status
     * @throws IntegrationException on HTTP errors
     */
    public static OrderResponse createOrder(String accountExternalId, Decimal amount) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(NAMED_CRED + '/api/v1/orders');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(30000);

        Map<String, Object> body = new Map<String, Object>{
            'customerId' => accountExternalId,
            'amount' => amount,
            'currency' => 'USD',
            'requestedDate' => Datetime.now().formatGMT('yyyy-MM-dd')
        };
        req.setBody(JSON.serialize(body));

        Http http = new Http();
        HttpResponse res = http.send(req);

        if (res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
            return (OrderResponse) JSON.deserialize(res.getBody(), OrderResponse.class);
        } else {
            logFailure(accountExternalId, res);
            throw new IntegrationException(
                'Order creation failed: HTTP ' + res.getStatusCode() + ' - ' + res.getBody()
            );
        }
    }

    /**
     * Retrieve order status from the external system.
     */
    public static OrderResponse getOrderStatus(String orderId) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(NAMED_CRED + '/api/v1/orders/' + EncodingUtil.urlEncode(orderId, 'UTF-8'));
        req.setMethod('GET');
        req.setHeader('Accept', 'application/json');
        req.setTimeout(15000);

        Http http = new Http();
        HttpResponse res = http.send(req);

        if (res.getStatusCode() == 200) {
            return (OrderResponse) JSON.deserialize(res.getBody(), OrderResponse.class);
        } else if (res.getStatusCode() == 404) {
            return null;
        } else {
            throw new IntegrationException(
                'Order status check failed: HTTP ' + res.getStatusCode()
            );
        }
    }

    private static void logFailure(String externalId, HttpResponse res) {
        Integration_Log__c log = new Integration_Log__c(
            Direction__c = 'Outbound',
            Endpoint__c = 'External_Service/orders',
            Request_Body__c = externalId,
            Response_Code__c = String.valueOf(res.getStatusCode()),
            Response_Body__c = res.getBody().left(32000),
            Status__c = 'Failed',
            Timestamp__c = Datetime.now()
        );
        insert log;
    }

    public class OrderResponse {
        public String orderId;
        public String status;
        public String message;
        public Decimal totalAmount;
    }

    public class IntegrationException extends Exception {}
}
