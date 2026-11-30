@IsTest
private class NPAClassifierTest {

    @IsTest
    static void standardBucket() {
        System.assertEquals('Standard', NPAClassifier.classify(null));
        System.assertEquals('Standard', NPAClassifier.classify(0));
        System.assertEquals('Standard', NPAClassifier.classify(90));
    }

    @IsTest
    static void subStandardBucket() {
        System.assertEquals('Sub-Standard', NPAClassifier.classify(91));
        System.assertEquals('Sub-Standard', NPAClassifier.classify(365));
    }

    @IsTest
    static void doubtfulBucket() {
        System.assertEquals('Doubtful', NPAClassifier.classify(366));
        System.assertEquals('Doubtful', NPAClassifier.classify(1095));
    }

    @IsTest
    static void lossBucket() {
        System.assertEquals('Loss', NPAClassifier.classify(1096));
        System.assertEquals('Loss', NPAClassifier.classify(3000));
    }
}