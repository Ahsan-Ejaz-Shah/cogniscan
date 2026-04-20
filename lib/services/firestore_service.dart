import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/test_result_model.dart';
import '../models/exercise_model.dart';
import '../models/appointment_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============ TEST RESULTS ============

  // Save test result
  Future<String> saveTestResult(TestResultModel result) async {
    final docRef = await _firestore
        .collection('testResults')
        .add(result.toFirestore());
    return docRef.id;
  }

  // Get test results for user
  Stream<List<TestResultModel>> getTestResultsForUser(String userId) {
    return _firestore
        .collection('testResults')
        .where('userId', isEqualTo: userId)
        .orderBy('testDate', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => TestResultModel.fromFirestore(doc))
              .toList(),
        );
  }

  // Get latest test result
  Future<TestResultModel?> getLatestTestResult(
    String userId,
    TestType type,
  ) async {
    final snapshot = await _firestore
        .collection('testResults')
        .where('userId', isEqualTo: userId)
        .where('testType', isEqualTo: type.name)
        .orderBy('testDate', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    return TestResultModel.fromFirestore(snapshot.docs.first);
  }

  // ============ EXERCISES ============

  // Get all exercises
  Stream<List<ExerciseModel>> getAllExercises() {
    return _firestore
        .collection('exercises')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ExerciseModel.fromFirestore(doc))
              .toList(),
        );
  }

  // Get exercises by category
  Stream<List<ExerciseModel>> getExercisesByCategory(
    ExerciseCategory category,
  ) {
    return _firestore
        .collection('exercises')
        .where('category', isEqualTo: category.name)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ExerciseModel.fromFirestore(doc))
              .toList(),
        );
  }

  // Get exercises by difficulty
  Stream<List<ExerciseModel>> getExercisesByDifficulty(
    DifficultyLevel difficulty,
  ) {
    return _firestore
        .collection('exercises')
        .where('difficulty', isEqualTo: difficulty.name)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ExerciseModel.fromFirestore(doc))
              .toList(),
        );
  }

  // Get recommended exercises based on test results
  Future<List<ExerciseModel>> getRecommendedExercises({
    required SeverityLevel severity,
    required TargetDisorder targetDisorder,
  }) async {
    DifficultyLevel difficulty;
    switch (severity) {
      case SeverityLevel.none:
        difficulty = DifficultyLevel.hard;
        break;
      case SeverityLevel.mild:
        difficulty = DifficultyLevel.medium;
        break;
      case SeverityLevel.moderate:
      case SeverityLevel.severe:
        difficulty = DifficultyLevel.easy;
        break;
    }

    final snapshot = await _firestore
        .collection('exercises')
        .where('difficulty', isEqualTo: difficulty.name)
        .where('isActive', isEqualTo: true)
        .get();

    return snapshot.docs
        .map((doc) => ExerciseModel.fromFirestore(doc))
        .where(
          (exercise) =>
              exercise.targetDisorder == targetDisorder ||
              exercise.targetDisorder == TargetDisorder.both,
        )
        .toList();
  }

  // Save exercise progress
  Future<String> saveExerciseProgress(ExerciseProgressModel progress) async {
    final docRef = await _firestore
        .collection('exerciseProgress')
        .add(progress.toFirestore());
    return docRef.id;
  }

  // Update exercise progress
  Future<void> updateExerciseProgress({
    required String progressId,
    bool? isCompleted,
    int? score,
    int? timeSpentMinutes,
    Map<String, dynamic>? feedback,
  }) async {
    final Map<String, dynamic> updateData = {};
    if (isCompleted != null) {
      updateData['isCompleted'] = isCompleted;
      updateData['completedAt'] = FieldValue.serverTimestamp();
    }
    if (score != null) updateData['score'] = score;
    if (timeSpentMinutes != null)
      updateData['timeSpentMinutes'] = timeSpentMinutes;
    if (feedback != null) updateData['feedback'] = feedback;

    if (updateData.isNotEmpty) {
      await _firestore
          .collection('exerciseProgress')
          .doc(progressId)
          .update(updateData);
    }
  }

  // Get exercise progress for user
  Stream<List<ExerciseProgressModel>> getExerciseProgressForUser(
    String userId,
  ) {
    return _firestore
        .collection('exerciseProgress')
        .where('userId', isEqualTo: userId)
        .orderBy('startedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ExerciseProgressModel.fromFirestore(doc))
              .toList(),
        );
  }

  // Get completed exercises count
  Future<int> getCompletedExercisesCount(String userId) async {
    final snapshot = await _firestore
        .collection('exerciseProgress')
        .where('userId', isEqualTo: userId)
        .where('isCompleted', isEqualTo: true)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  // ============ APPOINTMENTS ============

  // Create appointment
  Future<String> createAppointment(AppointmentModel appointment) async {
    final docRef = await _firestore
        .collection('appointments')
        .add(appointment.toFirestore());
    return docRef.id;
  }

  // Update appointment
  Future<void> updateAppointment({
    required String appointmentId,
    AppointmentStatus? status,
    String? notes,
    String? psychiatristNotes,
    String? meetingLink,
    bool? isPaid,
  }) async {
    final Map<String, dynamic> updateData = {
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (status != null) updateData['status'] = status.name;
    if (notes != null) updateData['notes'] = notes;
    if (psychiatristNotes != null)
      updateData['psychiatristNotes'] = psychiatristNotes;
    if (meetingLink != null) updateData['meetingLink'] = meetingLink;
    if (isPaid != null) updateData['isPaid'] = isPaid;

    await _firestore
        .collection('appointments')
        .doc(appointmentId)
        .update(updateData);
  }

  // Get appointments for parent
  Stream<List<AppointmentModel>> getAppointmentsForParent(String parentId) {
    return _firestore
        .collection('appointments')
        .where('parentId', isEqualTo: parentId)
        .orderBy('scheduledAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Recent appointments for parent or psychiatrist (split upcoming / past in UI).
  Stream<List<AppointmentModel>> streamAppointmentsForUser({
    required String userId,
    required bool isPsychiatrist,
    int limit = 80,
  }) {
    final field = isPsychiatrist ? 'psychiatristId' : 'parentId';
    return _firestore
        .collection('appointments')
        .where(field, isEqualTo: userId)
        .orderBy('scheduledAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList(),
        );
  }

  // Get appointments for psychiatrist
  Stream<List<AppointmentModel>> getAppointmentsForPsychiatrist(
    String psychiatristId,
  ) {
    return _firestore
        .collection('appointments')
        .where('psychiatristId', isEqualTo: psychiatristId)
        .orderBy('scheduledAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList(),
        );
  }

  // Get upcoming appointments
  Stream<List<AppointmentModel>> getUpcomingAppointments(
    String userId,
    bool isPsychiatrist,
  ) {
    final field = isPsychiatrist ? 'psychiatristId' : 'parentId';
    return _firestore
        .collection('appointments')
        .where(field, isEqualTo: userId)
        .where('scheduledAt', isGreaterThan: Timestamp.fromDate(DateTime.now()))
        .where('status', whereIn: ['pending', 'confirmed'])
        .orderBy('scheduledAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList(),
        );
  }

  // Get available psychiatrists (single-field query; filter in memory for rules quirks)
  Stream<List<Map<String, dynamic>>> getAvailablePsychiatrists() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'psychiatrist')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .where((doc) {
                final d = doc.data();
                if ((d['isActive'] ?? true) != true) return false;
                if ((d['isApproved'] ?? true) != true) return false;
                return true;
              })
              .map((doc) {
                final data = doc.data();
                final add = data['additionalInfo'] as Map<String, dynamic>?;
                return {
                  'id': doc.id,
                  'fullName': data['fullName'] ?? 'Doctor',
                  'profileImageUrl': data['profileImageUrl'],
                  'specialty':
                      data['specialty'] ??
                      add?['specialization']?.toString() ??
                      'Mental health',
                  'additionalInfo': data['additionalInfo'],
                };
              })
              .toList();
        });
  }

  // ============ ANALYTICS ============

  // Get user statistics
  Future<Map<String, dynamic>> getUserStatistics(String userId) async {
    final testResults = await _firestore
        .collection('testResults')
        .where('userId', isEqualTo: userId)
        .get();

    final exerciseProgress = await _firestore
        .collection('exerciseProgress')
        .where('userId', isEqualTo: userId)
        .get();

    final completedExercises = exerciseProgress.docs
        .where((doc) => doc.data()['isCompleted'] == true)
        .length;

    final totalScore = exerciseProgress.docs
        .where((doc) => doc.data()['score'] != null)
        .fold(0, (total, doc) => total + (doc.data()['score'] as int));

    return {
      'totalTests': testResults.docs.length,
      'totalExercises': exerciseProgress.docs.length,
      'completedExercises': completedExercises,
      'totalScore': totalScore,
      'averageScore': exerciseProgress.docs.isNotEmpty
          ? totalScore / exerciseProgress.docs.length
          : 0,
    };
  }

  // ============ ADMIN ============

  // Add exercise (admin)
  Future<String> addExercise(ExerciseModel exercise) async {
    final docRef = await _firestore
        .collection('exercises')
        .add(exercise.toFirestore());
    return docRef.id;
  }

  // Update exercise (admin)
  Future<void> updateExercise(
    String exerciseId,
    Map<String, dynamic> data,
  ) async {
    await _firestore.collection('exercises').doc(exerciseId).update(data);
  }

  // Delete exercise (admin)
  Future<void> deleteExercise(String exerciseId) async {
    await _firestore.collection('exercises').doc(exerciseId).update({
      'isActive': false,
    });
  }

  // Get all users (admin)
  Stream<List<Map<String, dynamic>>> getAllUsers() {
    return _firestore
        .collection('users')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // Get pending psychiatrists (admin)
  Stream<List<Map<String, dynamic>>> getPendingPsychiatrists() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'psychiatrist')
        .where('isApproved', isEqualTo: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }
}
