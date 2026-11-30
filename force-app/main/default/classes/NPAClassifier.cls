public inherited sharing class NPAClassifier {

    // Simplified DPD-based mapping for the project (not the full RBI rules):
    //   0-90 Standard | 91-365 Sub-Standard | 366-1095 Doubtful | 1096+ Loss
    public static String classify(Integer dpd) {
        if (dpd == null || dpd <= 90) return 'Standard';
        if (dpd <= 365)  return 'Sub-Standard';
        if (dpd <= 1095) return 'Doubtful';
        return 'Loss';
    }
}