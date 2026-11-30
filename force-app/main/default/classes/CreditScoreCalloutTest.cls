@IsTest
private class CreditScoreCalloutTest {

    private class StatusMock implements HttpCalloutMock {
        Integer code;
        StatusMock(Integer code) { this.code = code; }
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(code);
            res.setBody('{"args":{"score":"780"}}');
            return res;
        }
    }

    private class ThrowingMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            throw new CalloutException('Simulated outage');
        }
    }

    @IsTest
    static void parsesScoreOnSuccess() {
        Test.setMock(HttpCalloutMock.class, new StatusMock(200));
        System.assertEquals(780, CreditScoreCallout.fetchScore('ABCDE1234F'));
    }

    @IsTest
    static void returnsNullOnHttpError() {
        Test.setMock(HttpCalloutMock.class, new StatusMock(500));
        System.assertEquals(null, CreditScoreCallout.fetchScore('ABCDE1234F'));
    }

    @IsTest
    static void returnsNullOnException() {
        Test.setMock(HttpCalloutMock.class, new ThrowingMock());
        System.assertEquals(null, CreditScoreCallout.fetchScore('ABCDE1234F'));
    }

    @IsTest
    static void handlesMissingPAN() {
        Test.setMock(HttpCalloutMock.class, new StatusMock(200));
        System.assertEquals(780, CreditScoreCallout.fetchScore(null));
    }
}