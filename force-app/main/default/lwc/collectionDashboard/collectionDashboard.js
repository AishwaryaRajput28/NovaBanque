import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import getMyCases from '@salesforce/apex/CollectionDashboardController.getMyCases';
import getTodayCollected from '@salesforce/apex/CollectionDashboardController.getTodayCollected';

const COLUMNS = [
    { label: 'Loan account', fieldName: 'loanName' },
    { label: 'Overdue', fieldName: 'Overdue_Amount__c', type: 'currency', typeAttributes: { currencyCode: 'INR' } },
    { label: 'DPD', fieldName: 'DPD__c', type: 'number' },
    { label: 'Bucket', fieldName: 'Bucket__c' },
    { label: 'Status', fieldName: 'Status__c' }
];

export default class CollectionDashboard extends LightningElement {
    @api dailyTarget = 50000;
    columns = COLUMNS;
    rows = [];
    collected = 0;
    bucket30 = 0;
    bucket60 = 0;
    bucket90 = 0;

    casesResult;
    collectedResult;

    @wire(getMyCases)
    wiredCases(result) {
        this.casesResult = result;
        const { data } = result;
        if (data) {
            this.rows = data.map((r) => ({ ...r, loanName: r.Loan_Account__r ? r.Loan_Account__r.Name : '' }));
            this.bucket30 = data.filter((r) => r.DPD__c >= 30 && r.DPD__c < 60).length;
            this.bucket60 = data.filter((r) => r.DPD__c >= 60 && r.DPD__c < 90).length;
            this.bucket90 = data.filter((r) => r.DPD__c >= 90).length;
        }
    }

    @wire(getTodayCollected)
    wiredCollected(result) {
        this.collectedResult = result;
        if (result.data !== undefined) {
            this.collected = result.data;
        }
    }

    get progress() {
        return this.dailyTarget ? Math.min(100, (this.collected / this.dailyTarget) * 100) : 0;
    }

    handleRefresh() {
        return Promise.all([refreshApex(this.casesResult), refreshApex(this.collectedResult)]);
    }
}