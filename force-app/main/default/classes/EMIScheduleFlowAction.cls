public class EMIScheduleFlowAction {

    public class Request {
        @InvocableVariable(required=true)
        public Id loanAccountId;

        @InvocableVariable(required=true)
        public Decimal loanAmount;

        @InvocableVariable(required=true)
        public Decimal annualInterestRate;

        @InvocableVariable(required=true)
        public Integer tenureMonths;

        @InvocableVariable(required=true)
        public Date firstDueDate;
    }

    @InvocableMethod(label='Generate EMI Schedule')
    public static void generateEMI(List<Request> requests) {

        for (Request req : requests) {

            EMIScheduleRecordService.createSchedule(
                req.loanAccountId,
                req.loanAmount,
                req.annualInterestRate,
                req.tenureMonths,
                req.firstDueDate
            );
        }
    }
}