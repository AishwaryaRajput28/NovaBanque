import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import STATUS_FIELD from '@salesforce/schema/Loan_Application__c.Status__c';

const STEPS = ['Draft', 'Submitted', 'Under Review', 'Sanctioned'];
const NEXT = {
    'Draft': 'Complete the application and submit it.',
    'Submitted': 'Your application is queued for review.',
    'Under Review': 'A credit check is running. The Credit Manager will decide.',
    'Sanctioned': 'Loan sanctioned. Disbursement and your EMI schedule follow.'
};

export default class LoanApplicationTracker extends LightningElement {
    @api recordId;
    steps = STEPS.map((s) => ({ label: s, value: s }));

    @wire(getRecord, { recordId: '$recordId', fields: [STATUS_FIELD] })
    application;

    get status() {
        return this.application && this.application.data
            ? getFieldValue(this.application.data, STATUS_FIELD) : null;
    }
    get isRejected() { return this.status === 'Rejected'; }
    get currentStep() { return this.isRejected || !this.status ? 'Draft' : this.status; }
    get nextStep() { return NEXT[this.status] || ''; }
}