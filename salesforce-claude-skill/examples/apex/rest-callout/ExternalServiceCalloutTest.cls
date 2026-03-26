@isTest
private class ExternalServiceCalloutTest {

    // ----- Mock classes -----

    private class SuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(201);
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"orderId":"ORD-99001","status":"confirmed","message":"Order created","totalAmount":5000.00}');
            return res;
        }
    }

    private class NotFoundMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(404);
            res.setBody('{"error":"Not found"}');
            return res;
        }
    }

    private class ServerErrorMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('{"error":"Internal server error"}');
            return res;
        }
    }

    // ----- Tests -----

    @isTest
    static void testCreateOrderSuccess() {
        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        Test.startTest();
        ExternalServiceCallout.OrderResponse result =
            ExternalServiceCallout.createOrder('CUST-001', 5000.00);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertEquals('ORD-99001', result.orderId, 'Order ID should match');
        System.assertEquals('confirmed', result.status, 'Status should be confirmed');
        System.assertEquals(5000.00, result.totalAmount, 'Amount should match');
    }

    @isTest
    static void testCreateOrderServerError() {
        Test.setMock(HttpCalloutMock.class, new ServerErrorMock());

        Test.startTest();
        try {
            ExternalServiceCallout.createOrder('CUST-001', 5000.00);
            System.assert(false, 'Expected IntegrationException');
        } catch (ExternalServiceCallout.IntegrationException e) {
            System.assert(e.getMessage().contains('500'),
                'Exception should mention status code 500');
        }
        Test.stopTest();

        // Verify error was logged
        List<Integration_Log__c> logs = [
            SELECT Status__c, Response_Code__c FROM Integration_Log__c
        ];
        System.assertEquals(1, logs.size(), 'One log should be created');
        System.assertEquals('Failed', logs[0].Status__c, 'Log status should be Failed');
        System.assertEquals('500', logs[0].Response_Code__c, 'Log should capture status code');
    }

    @isTest
    static void testGetOrderStatusSuccess() {
        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        Test.startTest();
        ExternalServiceCallout.OrderResponse result =
            ExternalServiceCallout.getOrderStatus('ORD-99001');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Response should not be null');
    }

    @isTest
    static void testGetOrderStatusNotFound() {
        Test.setMock(HttpCalloutMock.class, new NotFoundMock());

        Test.startTest();
        ExternalServiceCallout.OrderResponse result =
            ExternalServiceCallout.getOrderStatus('ORD-NONE');
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for 404');
    }
}
