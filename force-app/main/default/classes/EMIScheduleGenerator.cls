public inherited sharing class EMIScheduleGenerator {

    public class EMIRow {
        public Integer monthNumber;
        public Decimal openingBalance;
        public Decimal emi;
        public Decimal principal;
        public Decimal interest;
        public Decimal closingBalance;

        public EMIRow(Integer monthNumber, Decimal openingBalance,
                      Decimal emi, Decimal principal, Decimal interest,
                      Decimal closingBalance) {
            this.monthNumber = monthNumber;
            this.openingBalance = openingBalance;
            this.emi = emi;
            this.principal = principal;
            this.interest = interest;
            this.closingBalance = closingBalance;
        }
    }

    public static List<EMIRow> generate(Decimal loanAmount,
                                        Decimal annualInterestRate,
                                        Integer tenureMonths) {
        List<EMIRow> schedule = new List<EMIRow>();

        if (loanAmount == null || loanAmount <= 0 ||
            annualInterestRate == null || annualInterestRate < 0 ||
            tenureMonths == null || tenureMonths <= 0) {
            throw new IllegalArgumentException(
                'Invalid loan amount, interest rate or tenure.');
        }

        Decimal monthlyRate = annualInterestRate / 1200;
        Decimal monthlyEMI;

        if (monthlyRate == 0) {
            monthlyEMI = (loanAmount / tenureMonths).setScale(2);
        } else {
            Decimal factor = (1 + monthlyRate).pow(tenureMonths);
            monthlyEMI = (loanAmount * monthlyRate * factor /
                          (factor - 1)).setScale(2);
        }

        Decimal balance = loanAmount;

        for (Integer month = 1; month <= tenureMonths; month++) {
            Decimal openingBalance = balance;
            Decimal interest = (openingBalance * monthlyRate).setScale(2);
            Decimal principal;
            Decimal emi;

            if (month == tenureMonths) {
                principal = openingBalance;
                emi = (principal + interest).setScale(2);
            } else {
                emi = monthlyEMI;
                principal = (emi - interest).setScale(2);
            }

            balance = (openingBalance - principal).setScale(2);
            if (balance < 0) balance = 0;

            schedule.add(new EMIRow(month, openingBalance, emi,
                                    principal, interest, balance));
        }
        return schedule;
    }
}