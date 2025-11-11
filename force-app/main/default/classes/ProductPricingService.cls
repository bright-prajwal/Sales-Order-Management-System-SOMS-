public with sharing class ProductPricingService {
    private static final Integer CACHE_TTL_SECONDS = 30;
    private static Map<String, PriceResult> cache = new Map<String, PriceResult>();

    public class PriceResult {
        @AuraEnabled public Decimal price;
        @AuraEnabled public String currency;
        @AuraEnabled public Datetime fetchedAt;
        public PriceResult(Decimal p, String c) {
            price = p; currency = c; fetchedAt = Datetime.now();
        }
    }

    @AuraEnabled(cacheable=true)
    public static PriceResult getLivePrice(String externalProductId) {
        if (String.isBlank(externalProductId)) {
            throw new AuraHandledException('externalProductId is required');
        }
        if (cache.containsKey(externalProductId)) {
            PriceResult pr = cache.get(externalProductId);
            if (Datetime.now().getTime() - pr.fetchedAt.getTime() <= CACHE_TTL_SECONDS * 1000) {
                return pr;
            }
        }
        PriceResult result = fetchPriceFromApi(externalProductId);
        cache.put(externalProductId, result);
        return result;
    }

    private static PriceResult fetchPriceFromApi(String externalProductId) {
        try {
            Http http = new Http();
            HttpRequest req = new HttpRequest();
            String endpoint = 'callout:PricingAPI/v1/price?productId=' + EncodingUtil.urlEncode(externalProductId, 'UTF-8');
            req.setEndpoint(endpoint);
            req.setMethod('GET');
            req.setTimeout(8000);
            HttpResponse res = http.send(req);

            if (res.getStatusCode() == 200) {
                Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                Decimal price = payload.containsKey('price') ? (Decimal) payload.get('price') : null;
                String currency = payload.containsKey('currency') ? String.valueOf(payload.get('currency')) : null;
                if (price == null) {
                    throw new AuraHandledException('Price not found in API response.');
                }
                return new PriceResult(price, currency);
            } else {
                throw new AuraHandledException('Pricing API returned status ' + res.getStatusCode());
            }
        } catch (Exception ex) {
            System.debug('Pricing API error: ' + ex.getMessage());
            // fallback to base price
            Product__c p = [SELECT Id, Base_Price__c FROM Product__c WHERE External_Product_Id__c = :externalProductId LIMIT 1];
            Decimal fallback = (p != null && p.Base_Price__c != null) ? p.Base_Price__c : 0;
            return new PriceResult(fallback, 'USD');
        }
    }
}
