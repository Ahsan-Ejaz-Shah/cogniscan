import 'package:cloud_firestore/cloud_firestore.dart';

enum ExerciseCategory { writing, reading, cognitive, motor }
enum DifficultyLevel { easy, medium, hard }
enum TargetDisorder { dyslexia, dysgraphia, both }

class ExerciseModel {
  final String id;
  final String title;
  final String description;
  final String instructions;
  final ExerciseCategory category;
  final DifficultyLevel difficulty;
  final TargetDisorder targetDisorder;
  final int durationMinutes;
  final String? imageUrl;
  final String? videoUrl;
  final List<String>? materials;
  final int points;
  final bool isActive;
  final Map<String, dynamic>? metadata;

  ExerciseModel({
    required this.id,
    required this.title,
    required this.description,
    required this.instructions,
    required this.category,
    required this.difficulty,
    required this.targetDisorder,
    required this.durationMinutes,
    this.imageUrl,
    this.videoUrl,
    this.materials,
    this.points = 10,
    this.isActive = true,
    this.metadata,
  });

  factory ExerciseModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ExerciseModel(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      instructions: data['instructions'] ?? '',
      category: ExerciseCategory.values.firstWhere(
        (e) => e.name == data['category'],
        orElse: () => ExerciseCategory.writing,
      ),
      difficulty: DifficultyLevel.values.firstWhere(
        (e) => e.name == data['difficulty'],
        orElse: () => DifficultyLevel.easy,
      ),
      targetDisorder: TargetDisorder.values.firstWhere(
        (e) => e.name == data['targetDisorder'],
        orElse: () => TargetDisorder.both,
      ),
      durationMinutes: data['durationMinutes'] ?? 10,
      imageUrl: data['imageUrl'],
      videoUrl: data['videoUrl'],
      materials: data['materials'] != null
          ? List<String>.from(data['materials'])
          : null,
      points: data['points'] ?? 10,
      isActive: data['isActive'] ?? true,
      metadata: data['metadata'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'instructions': instructions,
      'category': category.name,
      'difficulty': difficulty.name,
      'targetDisorder': targetDisorder.name,
      'durationMinutes': durationMinutes,
      'imageUrl': imageUrl,
      'videoUrl': videoUrl,
      'materials': materials,
      'points': points,
      'isActive': isActive,
      'metadata': metadata,
    };
  }

  String get categoryDisplayName {
    switch (category) {
      case ExerciseCategory.writing:
        return 'Writing';
      case ExerciseCategory.reading:
        return 'Reading';
      case ExerciseCategory.cognitive:
        return 'Cognitive';
      case ExerciseCategory.motor:
        return 'Motor Skills';
    }
  }

  String get difficultyDisplayName {
    switch (difficulty) {
      case DifficultyLevel.easy:
        return 'Easy';
      case DifficultyLevel.medium:
        return 'Medium';
      case DifficultyLevel.hard:
        return 'Hard';
    }
  }

  String get durationDisplay {
    if (durationMinutes < 60) {
      return '$durationMinutes min';
    }
    final hours = durationMinutes ~/ 60;
    final mins = durationMinutes % 60;
    return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
  }
}

class ExerciseProgressModel {
  final String id;
  final String exerciseId;
  final String userId;
  final DateTime startedAt;
  final DateTime? completedAt;
  final bool isCompleted;
  final int? score;
  final int? timeSpentMinutes;
  final Map<String, dynamic>? feedback;

  ExerciseProgressModel({
    required this.id,
    required this.exerciseId,
    required this.userId,
    required this.startedAt,
    this.completedAt,
    this.isCompleted = false,
    this.score,
    this.timeSpentMinutes,
    this.feedback,
  });

  factory ExerciseProgressModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ExerciseProgressModel(
      id: doc.id,
      exerciseId: data['exerciseId'] ?? '',
      userId: data['userId'] ?? '',
      startedAt: (data['startedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      isCompleted: data['isCompleted'] ?? false,
      score: data['score'],
      timeSpentMinutes: data['timeSpentMinutes'],
      feedback: data['feedback'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'exerciseId': exerciseId,
      'userId': userId,
      'startedAt': Timestamp.fromDate(startedAt),
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'isCompleted': isCompleted,
      'score': score,
      'timeSpentMinutes': timeSpentMinutes,
      'feedback': feedback,
    };
  }
}


