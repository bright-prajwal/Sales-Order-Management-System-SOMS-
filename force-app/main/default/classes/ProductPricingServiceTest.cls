@IsTest
private class ProductPricingServiceTest {
    class PricingMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            res.setBody('{"price": 99.99, "currency": "USD"}');
            return res;
        }
    }

    @IsTest static void testGetLivePrice() {
        Product__c p = new Product__c(Name='Test Prod', SKU__c='TP-1', External_Product_Id__c='EXT-123', Base_Price__c=50, Is_Active__c=true);
        insert p;

        Test.setMock(HttpCalloutMock.class, new PricingMock());
        Test.startTest();
            ProductPricingService.PriceResult pr = ProductPricingService.getLivePrice('EXT-123');
        Test.stopTest();

        System.assertNotEquals(null, pr);
        System.assertEquals(99.99, pr.price);
        System.assertEquals('USD', pr.currency);
    }

    @IsTest static void testFetchFallbackOnError() {
        Test.setMock(HttpCalloutMock.class, new HttpCalloutMock() {
            public HttpResponse respond(HTTPRequest req) {
                HttpResponse r = new HttpResponse();
                r.setStatusCode(500);
                r.setBody('{"error":"server"}');
                return r;
            }
        });
        Product__c p = new Product__c(Name='Fallback Prod', SKU__c='FP-1', External_Product_Id__c='EXT-ERR', Base_Price__c=75, Is_Active__c=true);
        insert p;

        Test.startTest();
            ProductPricingService.PriceResult pr = ProductPricingService.getLivePrice('EXT-ERR');
        Test.stopTest();
        System.assertEquals(75, pr.price);
    }
}
