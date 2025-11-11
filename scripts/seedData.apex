List<Product__c> prods = new List<Product__c>{
    new Product__c(Name='Blue Widget', SKU__c='BW-1', External_Product_Id__c='BWEXT1', Base_Price__c=20, Is_Active__c=true),
    new Product__c(Name='Red Widget', SKU__c='RW-1', External_Product_Id__c='RWEXT1', Base_Price__c=30, Is_Active__c=true)
};
insert prods;
List<Inventory__c> inv = new List<Inventory__c>{
    new Inventory__c(Product__c=prods[0].Id, Quantity_On_Hand__c=100),
    new Inventory__c(Product__c=prods[1].Id, Quantity_On_Hand__c=50)
};
insert inv;
System.debug('Seed data created');