import { LightningElement, track } from 'lwc';
import getActiveProducts from '@salesforce/apex/OrderController.getActiveProducts';
import getLivePrice from '@salesforce/apex/ProductPricingService.getLivePrice';
import createOrder from '@salesforce/apex/OrderController.createOrder';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class OrderBuilder extends LightningElement {
  @track products = [];
  @track productOptions = [];
  selectedProductId;
  selectedExtProductId;
  selectedProductPrice;
  selectedProductCurrency;
  selectedQuantity = 1;
  @track lines = [];
  lineCounter = 0;

  connectedCallback() {
    this.loadProducts();
  }

  loadProducts() {
    getActiveProducts()
      .then(result => {
        this.products = result;
        this.productOptions = this.products.map(p => ({ label: p.Name, value: p.Id }));
      })
      .catch(error => {
        this.showToast('Error', error.body ? error.body.message : error.message, 'error');
      });
  }

  handleProductChange(e) {
    this.selectedProductId = e.detail.value;
    const p = this.products.find(x => x.Id === this.selectedProductId);
    if (p && p.External_Product_Id__c) {
      this.selectedExtProductId = p.External_Product_Id__c;
      getLivePrice({ externalProductId: this.selectedExtProductId })
        .then(res => {
          this.selectedProductPrice = res.price;
          this.selectedProductCurrency = res.currency;
        })
        .catch(err => {
          this.selectedProductPrice = p.Base_Price__c;
          this.selectedProductCurrency = 'USD';
        });
    } else {
      this.selectedProductPrice = p ? p.Base_Price__c : null;
      this.selectedProductCurrency = 'USD';
    }
  }

  handleQtyChange(e) {
    this.selectedQuantity = parseInt(e.detail.value, 10);
  }

  addLine() {
    if (!this.selectedProductId) return;
    const p = this.products.find(x => x.Id === this.selectedProductId);
    const unitPrice = this.selectedProductPrice || p.Base_Price__c || 0;
    const qty = this.selectedQuantity || 1;
    const id = 'L' + (++this.lineCounter);
    const line = { id, productId: p.Id, productName: p.Name, quantity: qty, unitPrice, lineTotal: unitPrice * qty };
    this.lines = [...this.lines, line];
  }

  removeLine(e) {
    const id = e.currentTarget.dataset.id;
    this.lines = this.lines.filter(l => l.id !== id);
  }

  get orderTotal() {
    return this.lines.reduce((sum, l) => sum + (l.lineTotal || 0), 0);
  }

  submitOrder() {
    const header = { Name: 'ORD-' + Date.now(), Status__c: 'Draft' };
    const lineSObjects = this.lines.map(l => ({ Product__c: l.productId, Quantity__c: l.quantity, Unit_Price__c: l.unitPrice }));
    createOrder({ order: header, lines: lineSObjects })
      .then(result => {
        this.showToast('Success', 'Order created', 'success');
        this.lines = [];
      })
      .catch(err => {
        this.showToast('Error', err.body ? err.body.message : err.message, 'error');
      });
  }

  showToast(title, message, variant) {
    this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
  }
}
