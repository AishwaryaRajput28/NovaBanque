@IsTest
private class EMIScheduleGeneratorTest {

    @IsTest
    static void testReducingBalanceSchedule() {
        List<EMIScheduleGenerator.EMIRow> schedule =
            EMIScheduleGenerator.generate(500000, 10, 12);

        System.assertEquals(12, schedule.size());
        System.assertEquals(500000, schedule[0].openingBalance);
        System.assertEquals(4166.67, schedule[0].interest);
        System.assertEquals(0, schedule[11].closingBalance);
        System.assert(schedule[0].principal > 0);
        System.assert(schedule[0].emi > 0);
    }

    @IsTest
    static void testZeroInterestSchedule() {
        List<EMIScheduleGenerator.EMIRow> schedule =
            EMIScheduleGenerator.generate(12000, 0, 12);

        System.assertEquals(12, schedule.size());
        System.assertEquals(1000, schedule[0].emi);
        System.assertEquals(0, schedule[0].interest);
        System.assertEquals(0, schedule[11].closingBalance);
    }

    @IsTest
    static void testInvalidInputThrows() {
        Boolean thrown = false;
        try {
            EMIScheduleGenerator.generate(-1, 10, 12);
        } catch (IllegalArgumentException e) {
            thrown = true;
        }
        System.assert(thrown, 'Invalid amount should throw an exception.');
    }
}