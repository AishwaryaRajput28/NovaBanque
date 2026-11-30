public with sharing class CreditScoreCallout {

    // DEMO ONLY: httpbin echoes query params back, so we send a pseudo-score and read it from "args".
    public static Integer fetchScore(String pan) {
        Integer demoScore = 600 + Math.mod(Math.abs((pan == null ? 'X' : pan).hashCode()), 300);
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Credit_Score_API/get?score=' + demoScore);
        req.setMethod('GET');
        req.setTimeout(60000);
        try {
            HttpResponse res = new Http().send(req);
            if (res.getStatusCode() == 200) {
                Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                Map<String, Object> args = (Map<String, Object>) body.get('args');
                return Integer.valueOf((String) args.get('score'));
            }
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Credit score callout failed: ' + e.getMessage());
        }
        return null;
    }
}