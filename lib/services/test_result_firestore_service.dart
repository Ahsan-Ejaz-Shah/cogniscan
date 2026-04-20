import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/prediction_api_response.dart';

/// `users/{uid}/test_results` — same fields [TestResultScreen] reads.
class TestResultFirestoreService {
  TestResultFirestoreService._();

  static Map<String, dynamic> buildPayload({
    required String testType,
    required double score,
    required String apiPrediction,
    required double processingTime,
    PredictionApiResponse? api,
  }) {
    return {
      'testType': testType,
      'score': score,
      'date': FieldValue.serverTimestamp(),
      'apiPrediction': apiPrediction,
      'processingTime': processingTime,
      if (api != null) 'apiResponse': api.toLogMap(),
    };
  }

  static Future<String> saveForUser({
    required String uid,
    required String testType,
    required double score,
    required String apiPrediction,
    required double processingTime,
    PredictionApiResponse? api,
  }) async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('test_results')
        .add(
          buildPayload(
            testType: testType,
            score: score,
            apiPrediction: apiPrediction,
            processingTime: processingTime,
            api: api,
          ),
        );
    return doc.id;
  }

  static Future<void> deleteForUser({
    required String uid,
    required String docId,
  }) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('test_results')
        .doc(docId)
        .delete();
  }
}
