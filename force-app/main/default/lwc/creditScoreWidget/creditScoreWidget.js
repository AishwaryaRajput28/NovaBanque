import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue, notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import SCORE_FIELD from '@salesforce/schema/Customer__c.Credit_Score__c';
import refreshScore from '@salesforce/apex/CreditScoreController.refreshScore';

const MIN = 300;
const MAX = 900;
const ARC_LENGTH = 251.33;

export default class CreditScoreWidget extends LightningElement {
    @api recordId;
    isLoading = false;

    factors = [
        'Payment history: on-time EMIs raise your score',
        'Credit utilisation: using less of your limit helps',
        'Length of credit history',
        'Recent credit enquiries and new loans'
    ];
    tips = [
        'Pay every EMI on or before the due date',
        'Keep credit card balances well below the limit',
        'Avoid applying for several loans in a short period',
        'Check your credit report for errors'
    ];

    @wire(getRecord, { recordId: '$recordId', fields: [SCORE_FIELD] })
    customer;

    get score() {
        return this.customer && this.customer.data
            ? getFieldValue(this.customer.data, SCORE_FIELD) : null;
    }
    get hasScore() { return this.score !== null && this.score !== undefined; }
    get dashArray() {
        const pct = Math.min(Math.max((this.score - MIN) / (MAX - MIN), 0), 1);
        return `${(pct * ARC_LENGTH).toFixed(2)} ${ARC_LENGTH}`;
    }
    get rating() {
        const s = this.score;
        if (s >= 800) return 'Excellent';
        if (s >= 740) return 'Very good';
        if (s >= 670) return 'Good';
        if (s >= 580) return 'Fair';
        return 'Poor';
    }

    async handleRefresh() {
        this.isLoading = true;
        try {
            await refreshScore({ customerId: this.recordId });
            await notifyRecordUpdateAvailable([{ recordId: this.recordId }]);
            this.dispatchEvent(new ShowToastEvent({ title: 'Credit score updated', variant: 'success' }));
        } catch (e) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Could not refresh the score',
                message: e.body ? e.body.message : 'Unexpected error', variant: 'error' }));
        } finally {
            this.isLoading = false;
        }
    }
}