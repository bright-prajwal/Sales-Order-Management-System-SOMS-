public with sharing class OrderController {
    @AuraEnabled(cacheable=true)
    public static List<Product__c> getActiveProducts() {
        return [SELECT Id, Name, SKU__c, External_Product_Id__c, Base_Price__c FROM Product__c WHERE Is_Active__c = true ORDER BY Name];
    }

    @AuraEnabled
    public static Order__c createOrder(Order__c order, List<OrderLineItem__c> lines) {
        if (order == null) throw new AuraHandledException('Order header required');
        if (lines == null || lines.isEmpty()) throw new AuraHandledException('At least one order line required');

        // Basic validation: check inventory
        for (OrderLineItem__c l : lines) {
            Inventory__c inv = [SELECT Id, Quantity_On_Hand__c FROM Inventory__c WHERE Product__c = :l.Product__c LIMIT 1];
            if (inv == null) {
                throw new AuraHandledException('No inventory record found for product ' + l.Product__c);
            }
            if (inv.Quantity_On_Hand__c < l.Quantity__c) {
                throw new AuraHandledException('Insufficient inventory for product Id ' + l.Product__c);
            }
        }

        insert order;

        Decimal total = 0;
        for (OrderLineItem__c l : lines) {
            l.Order__c = order.Id;
            l.Line_Total__c = (l.Unit_Price__c == null ? 0 : l.Unit_Price__c) * (l.Quantity__c == null ? 0 : l.Quantity__c);
            total += l.Line_Total__c;
        }
        insert lines;

        order.Total_Amount__c = total;
        order.Status__c = 'Submitted';
        update order;

        for (OrderLineItem__c l : lines) {
            Inventory__c inv = [SELECT Id, Quantity_On_Hand__c FROM Inventory__c WHERE Product__c = :l.Product__c LIMIT 1 FOR UPDATE];
            inv.Quantity_On_Hand__c = inv.Quantity_On_Hand__c - l.Quantity__c;
            update inv;
        }

        return order;
    }
}
