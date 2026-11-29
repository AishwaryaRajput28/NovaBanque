import { LightningElement, api, wire } from 'lwc';
import getSchedule from '@salesforce/apex/EMIController.getSchedule';

export default class EmiCalendar extends LightningElement {
    @api recordId;
    rows = [];
    error;
    paidCount = 0;
    overdueCount = 0;
    upcomingCount = 0;

    @wire(getSchedule, { loanAccountId: '$recordId' })
    wiredSchedule({ data, error }) {
        if (data) {
            const today = new Date().toISOString().slice(0, 10);
            let paid = 0, overdue = 0, upcoming = 0;
            this.rows = data.map((r) => {
                let label = 'Upcoming';
                let theme = 'slds-theme_warning';
                if (r.Status__c === 'Paid') {
                    label = 'Paid'; theme = 'slds-theme_success'; paid++;
                } else if (r.Due_Date__c < today) {
                    label = 'Overdue'; theme = 'slds-theme_error'; overdue++;
                } else {
                    upcoming++;
                }
                return { ...r, label, badgeClass: `slds-badge ${theme}` };
            });
            this.paidCount = paid;
            this.overdueCount = overdue;
            this.upcomingCount = upcoming;
            this.error = undefined;
        } else if (error) {
            this.error = error.body ? error.body.message : 'Could not load the schedule.';
            this.rows = [];
        }
    }
}