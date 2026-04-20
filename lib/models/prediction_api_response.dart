import 'dart:convert';

/// Root JSON from `POST /predict` (current Space shape).
class PredictionApiResponse {
  final ClassificationPayload classification;
  final FeedbackPayload feedback;
  final double processingTime;

  const PredictionApiResponse({
    required this.classification,
    required this.feedback,
    required this.processingTime,
  });

  factory PredictionApiResponse.fromJson(Map<String, dynamic> json) {
    return PredictionApiResponse(
      classification: ClassificationPayload.fromJson(
        json['classification'] as Map<String, dynamic>?,
      ),
      feedback: FeedbackPayload.fromJson(
        json['feedback'] as Map<String, dynamic>?,
      ),
      processingTime: _asDouble(json['processing_time']),
    );
  }

  static double _asDouble(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  static PredictionApiResponse? tryParse(String body) {
    try {
      final map = jsonDecode(body) as Map<String, dynamic>;
      return PredictionApiResponse.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toLogMap() => {
    'classification': classification.toLogMap(),
    'feedback': feedback.toLogMap(),
    'processing_time': processingTime,
  };
}

class ClassificationPayload {
  /// API key is `class` (reserved word); we store as [label].
  final String label;
  final double probability;

  const ClassificationPayload({required this.label, required this.probability});

  factory ClassificationPayload.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const ClassificationPayload(label: 'Unknown', probability: 0);
    }
    return ClassificationPayload(
      label: json['class']?.toString() ?? 'Unknown',
      probability: _asDouble(json['probability']),
    );
  }

  static double _asDouble(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  Map<String, dynamic> toLogMap() => {
    'class': label,
    'probability': probability,
  };
}

class FeedbackPayload {
  final String summary;
  final String fullText;
  final String learningPlan;
  final String alignmentIssues;
  final String spacingIssues;
  final List<String> dysgraphicWords;
  final List<String> spellingErrors;

  const FeedbackPayload({
    required this.summary,
    required this.fullText,
    required this.learningPlan,
    required this.alignmentIssues,
    required this.spacingIssues,
    required this.dysgraphicWords,
    required this.spellingErrors,
  });

  factory FeedbackPayload.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const FeedbackPayload(
        summary: '',
        fullText: '',
        learningPlan: '',
        alignmentIssues: '',
        spacingIssues: '',
        dysgraphicWords: [],
        spellingErrors: [],
      );
    }
    return FeedbackPayload(
      summary: json['summary']?.toString() ?? '',
      fullText: json['full_text']?.toString() ?? '',
      learningPlan: json['learning_plan']?.toString() ?? '',
      alignmentIssues: json['alignment_issues']?.toString() ?? '',
      spacingIssues: json['spacing_issues']?.toString() ?? '',
      dysgraphicWords: _stringList(json['dysgraphic_words']),
      spellingErrors: _stringList(json['spelling_errors']),
    );
  }

  static List<String> _stringList(dynamic v) {
    if (v is List) {
      return v.map((e) => e.toString()).toList();
    }
    return const [];
  }

  Map<String, dynamic> toLogMap() => {
    'summary': summary,
    'full_text': fullText,
    'learning_plan': learningPlan,
    'alignment_issues': alignmentIssues,
    'spacing_issues': spacingIssues,
    'dysgraphic_words': dysgraphicWords,
    'spelling_errors': spellingErrors,
  };
}

/// Flat values used by [TakeTestScreen] / [TestResultScreen].
class PredictionResult {
  final String prediction;
  final double confidence;
  final double processingTime;
  final PredictionApiResponse? api;

  const PredictionResult({
    required this.prediction,
    required this.confidence,
    required this.processingTime,
    this.api,
  });

  factory PredictionResult.fromJson(Map<String, dynamic> json) {
    if (json['classification'] is Map<String, dynamic>) {
      final api = PredictionApiResponse.fromJson(json);
      return PredictionResult(
        prediction: api.classification.label,
        confidence: api.classification.probability.clamp(0.0, 1.0),
        processingTime: api.processingTime,
        api: api,
      );
    }
    return PredictionResult(
      prediction: json['prediction']?.toString() ?? 'Unknown',
      confidence: _asDouble(json['confidence']),
      processingTime: _asDouble(json['processing_time']),
      api: null,
    );
  }

  static double _asDouble(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  Map<String, dynamic> toLogMap() => {
    'prediction': prediction,
    'confidence': confidence,
    'processing_time': processingTime,
    if (api != null) 'api': api!.toLogMap(),
  };
}
