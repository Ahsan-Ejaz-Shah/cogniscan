import 'package:cloud_firestore/cloud_firestore.dart';

enum TestType { initial, dyslexia, dysgraphia }
enum SeverityLevel { none, mild, moderate, severe }

class TestResultModel {
  final String id;
  final String userId;
  final TestType testType;
  final double score; // AI probability score between 0 and 1
  final SeverityLevel severity;
  final DateTime testDate;
  final String? handwritingImageUrl;
  final Map<String, dynamic>? analysisDetails;
  final List<String>? recommendedExerciseIds;
  final String? notes;

  TestResultModel({
    required this.id,
    required this.userId,
    required this.testType,
    required this.score,
    required this.severity,
    required this.testDate,
    this.handwritingImageUrl,
    this.analysisDetails,
    this.recommendedExerciseIds,
    this.notes,
  });

  factory TestResultModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TestResultModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      testType: TestType.values.firstWhere(
        (e) => e.name == data['testType'],
        orElse: () => TestType.initial,
      ),
      score: (data['score'] ?? 0.0).toDouble(),
      severity: SeverityLevel.values.firstWhere(
        (e) => e.name == data['severity'],
        orElse: () => SeverityLevel.none,
      ),
      testDate: (data['testDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      handwritingImageUrl: data['handwritingImageUrl'],
      analysisDetails: data['analysisDetails'],
      recommendedExerciseIds: data['recommendedExerciseIds'] != null
          ? List<String>.from(data['recommendedExerciseIds'])
          : null,
      notes: data['notes'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'testType': testType.name,
      'score': score,
      'severity': severity.name,
      'testDate': Timestamp.fromDate(testDate),
      'handwritingImageUrl': handwritingImageUrl,
      'analysisDetails': analysisDetails,
      'recommendedExerciseIds': recommendedExerciseIds,
      'notes': notes,
    };
  }

  static SeverityLevel calculateSeverity(double score) {
    if (score < 0.25) return SeverityLevel.none;
    if (score < 0.50) return SeverityLevel.mild;
    if (score < 0.75) return SeverityLevel.moderate;
    return SeverityLevel.severe;
  }

  String get severityDisplayName {
    switch (severity) {
      case SeverityLevel.none:
        return 'No Difficulty Detected';
      case SeverityLevel.mild:
        return 'Mild Difficulty';
      case SeverityLevel.moderate:
        return 'Moderate Difficulty';
      case SeverityLevel.severe:
        return 'Severe Difficulty';
    }
  }

  String get testTypeDisplayName {
    switch (testType) {
      case TestType.initial:
        return 'Initial Screening';
      case TestType.dyslexia:
        return 'Dyslexia Test';
      case TestType.dysgraphia:
        return 'Dysgraphia Test';
    }
  }

  int get scorePercentage => (score * 100).round();
}


