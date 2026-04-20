import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/user_logger.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/animated_card.dart';
import '../../models/prediction_api_response.dart';
import '../../models/test_result_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/test_result_firestore_service.dart';
import '../exercises/exercises_screen.dart';
import '../appointments/appointments_screen.dart';

class TestResultScreen extends StatefulWidget {
  // Can be initialized with direct values OR a resultId to fetch from Firestore
  final String? testType;
  final double? score;
  final String? resultId;

  /// Raw label from `/predict` (e.g. "Potential Dysgraphia").
  final String? apiPrediction;
  final double? processingTimeSeconds;
  final PredictionApiResponse? apiResponse;

  const TestResultScreen({
    super.key,
    this.testType,
    this.score,
    this.resultId,
    this.apiPrediction,
    this.processingTimeSeconds,
    this.apiResponse,
  }) : assert(
         resultId != null || (testType != null && score != null),
         'Either resultId or both testType and score must be provided',
       );

  @override
  State<TestResultScreen> createState() => _TestResultScreenState();
}

class _TestResultScreenState extends State<TestResultScreen> {
  /// Filled after a deferred save when opening without [TestResultScreen.resultId].
  String? _deferredSavedDocId;
  bool _deferredSaveStarted = false;

  @override
  void initState() {
    super.initState();
    if (widget.resultId != null) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _deferredAutoSaveIfNeeded(),
    );
  }

  Future<void> _deferredAutoSaveIfNeeded() async {
    if (_deferredSaveStarted) return;
    _deferredSaveStarted = true;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final id = await TestResultFirestoreService.saveForUser(
        uid: uid,
        testType: widget.testType!,
        score: widget.score!.clamp(0.0, 1.0),
        apiPrediction: widget.apiPrediction ?? '',
        processingTime: widget.processingTimeSeconds ?? 0,
        api: widget.apiResponse,
      );
      if (!mounted) return;
      setState(() => _deferredSavedDocId = id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Result saved to your account'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e, st) {
      UserLogger.modelError('test_result_auto_save', e, st);
    }
  }

  Future<void> _confirmAndDeleteSavedResult(String uid, String docId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this result?'),
        content: const Text(
          'It will be removed from your saved tests. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await TestResultFirestoreService.deleteForUser(uid: uid, docId: docId);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not delete: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.resultId != null) {
      return _buildWithFirestore(context);
    }
    return _buildResultScreen(
      context,
      widget.testType!,
      widget.score!,
      apiPrediction: widget.apiPrediction,
      processingTimeSeconds: widget.processingTimeSeconds,
      apiResponse: widget.apiResponse,
      persistedFirestoreResultId: _deferredSavedDocId,
    );
  }

  Widget _buildWithFirestore(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    if (user == null) {
      return _buildErrorScreen(context, 'User not logged in');
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('test_results')
          .doc(widget.resultId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return _buildErrorScreen(context, 'Result not found');
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final fetchedTestType = data['testType'] ?? 'Test';
        final fetchedScore = (data['score'] ?? 0.0).toDouble();
        PredictionApiResponse? storedApi;
        final rawApi = data['apiResponse'];
        if (rawApi is Map<String, dynamic>) {
          try {
            storedApi = PredictionApiResponse.fromJson(rawApi);
          } catch (_) {}
        }

        return _buildResultScreen(
          context,
          fetchedTestType,
          fetchedScore,
          apiPrediction: data['apiPrediction']?.toString(),
          processingTimeSeconds: (data['processingTime'] as num?)?.toDouble(),
          apiResponse: storedApi,
          persistedFirestoreResultId: widget.resultId,
        );
      },
    );
  }

  Widget _buildErrorScreen(BuildContext context, String message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark
              ? AppColors.darkBackgroundGradient
              : AppColors.backgroundGradient,
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Iconsax.warning_2, size: 64, color: AppColors.error),
                const SizedBox(height: 16),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                CustomButton(
                  text: 'Go Back',
                  onPressed: () => Navigator.pop(context),
                  icon: Iconsax.arrow_left,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultScreen(
    BuildContext context,
    String type,
    double scoreValue, {
    String? apiPrediction,
    double? processingTimeSeconds,
    PredictionApiResponse? apiResponse,
    String? persistedFirestoreResultId,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final uid = context.watch<AuthProvider>().user?.uid;
    final deleteDocId = persistedFirestoreResultId;
    final deleteUid = uid;
    final api = apiResponse;
    final severity = TestResultModel.calculateSeverity(scoreValue);

    Color severityColor;
    switch (severity) {
      case SeverityLevel.none:
        severityColor = AppColors.severityNone;
        break;
      case SeverityLevel.mild:
        severityColor = AppColors.severityMild;
        break;
      case SeverityLevel.moderate:
        severityColor = AppColors.severityModerate;
        break;
      case SeverityLevel.severe:
        severityColor = AppColors.severitySevere;
        break;
    }

    String severityText;
    switch (severity) {
      case SeverityLevel.none:
        severityText = 'No Difficulty Detected';
        break;
      case SeverityLevel.mild:
        severityText = 'Mild Difficulty';
        break;
      case SeverityLevel.moderate:
        severityText = 'Moderate Difficulty';
        break;
      case SeverityLevel.severe:
        severityText = 'Severe Difficulty';
        break;
    }

    String severityDescription;
    switch (severity) {
      case SeverityLevel.none:
        severityDescription =
            'The analysis shows no significant signs of learning difficulties. Continue with regular practice to maintain progress.';
        break;
      case SeverityLevel.mild:
        severityDescription =
            'Minor indicators were detected. Targeted exercises can help address these areas effectively.';
        break;
      case SeverityLevel.moderate:
        severityDescription =
            'Some significant indicators were found. A combination of exercises and professional guidance is recommended.';
        break;
      case SeverityLevel.severe:
        severityDescription =
            'Significant indicators were detected. We strongly recommend consulting with a specialist for personalized support.';
        break;
    }

    String testTitle;
    switch (type.toLowerCase()) {
      case 'initial':
        testTitle = 'Initial Screening';
        break;
      case 'dyslexia':
        testTitle = 'Dyslexia Test';
        break;
      case 'dysgraphia':
        testTitle = 'Dysgraphia Test';
        break;
      default:
        testTitle = type;
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark
              ? AppColors.darkBackgroundGradient
              : AppColors.backgroundGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // App Bar
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurface
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Iconsax.arrow_left,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Test Results',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (deleteDocId != null && deleteUid != null)
                      IconButton(
                        tooltip: 'Delete saved result',
                        onPressed: () => _confirmAndDeleteSavedResult(
                          deleteUid,
                          deleteDocId,
                        ),
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkSurface
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Iconsax.trash, color: AppColors.error),
                        ),
                      ),
                    IconButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Share feature coming soon!'),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        );
                      },
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurface
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Iconsax.share,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn().slideY(begin: -0.2, end: 0),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // Score Circle
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: severityColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: CircularPercentIndicator(
                          radius: 80,
                          lineWidth: 12,
                          percent: scoreValue.clamp(0.0, 1.0),
                          center: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${(scoreValue * 100).round()}%',
                                style: TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                  color: severityColor,
                                ),
                              ),
                              Text(
                                'Score',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          progressColor: severityColor,
                          backgroundColor: severityColor.withOpacity(0.2),
                          circularStrokeCap: CircularStrokeCap.round,
                          animation: true,
                          animationDuration: 1500,
                        ),
                      ).animate().scale(
                        delay: 200.ms,
                        curve: Curves.elasticOut,
                      ),
                      const SizedBox(height: 24),
                      // Severity Badge
                      Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: severityColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: severityColor.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  severity == SeverityLevel.none
                                      ? Iconsax.tick_circle
                                      : Iconsax.warning_2,
                                  color: severityColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  severityText,
                                  style: TextStyle(
                                    color: severityColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          )
                          .animate()
                          .fadeIn(delay: 400.ms)
                          .slideY(begin: 0.2, end: 0),
                      const SizedBox(height: 16),
                      Text(
                        testTitle,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      ).animate().fadeIn(delay: 500.ms),
                      if (api != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          api.classification.label,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                        ).animate().fadeIn(delay: 520.ms),
                        Text(
                          'Model confidence ${(api.classification.probability * 100).toStringAsFixed(1)}%',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 32),
                      AnimatedCard(
                        animationDelay: 600,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Iconsax.info_circle,
                                  color: AppColors.primary,
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                const Text(
                                  'Analysis Summary',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              (api?.feedback.summary.isNotEmpty ?? false)
                                  ? api!.feedback.summary
                                  : severityDescription,
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                                height: 1.6,
                              ),
                            ),
                            if (api?.feedback.summary.isNotEmpty ?? false) ...[
                              const SizedBox(height: 12),
                              Text(
                                severityDescription,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark
                                      ? AppColors.darkTextTertiary
                                      : AppColors.textTertiary,
                                  height: 1.5,
                                ),
                              ),
                            ],
                            if (apiPrediction != null &&
                                apiPrediction.isNotEmpty &&
                                api == null) ...[
                              const SizedBox(height: 16),
                              Text(
                                'Model output: $apiPrediction',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary,
                                  height: 1.5,
                                ),
                              ),
                            ],
                            if (processingTimeSeconds != null &&
                                processingTimeSeconds > 0) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Server processing: ${processingTimeSeconds.toStringAsFixed(2)}s',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (api != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: _ApiFeedbackCard(
                            feedback: api.feedback,
                            isDark: isDark,
                          ),
                        ),
                      const SizedBox(height: 20),
                      // Recommendations Card
                      AnimatedCard(
                        animationDelay: 700,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Recommendations',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _RecommendationItem(
                              icon: Iconsax.activity,
                              title: 'Practice Exercises',
                              description:
                                  'Complete daily exercises to improve skills',
                              color: AppColors.success,
                            ),
                            if (severity != SeverityLevel.none) ...[
                              _RecommendationItem(
                                icon: Iconsax.calendar_1,
                                title: 'Schedule Consultation',
                                description:
                                    'Meet with a specialist for guidance',
                                color: AppColors.psychiatristColor,
                              ),
                            ],
                            _RecommendationItem(
                              icon: Iconsax.chart_2,
                              title: 'Track Progress',
                              description: 'Monitor your improvement over time',
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      // Action Buttons
                      CustomButton(
                            text: 'View Recommended Exercises',
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ExercisesScreen(),
                                ),
                              );
                            },
                            icon: Iconsax.activity,
                          )
                          .animate()
                          .fadeIn(delay: 800.ms)
                          .slideY(begin: 0.1, end: 0),
                      const SizedBox(height: 16),
                      CustomButton(
                            text: 'Book Consultation',
                            type: ButtonType.outlined,
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const AppointmentsScreen(),
                                ),
                              );
                            },
                            icon: Iconsax.calendar_1,
                          )
                          .animate()
                          .fadeIn(delay: 900.ms)
                          .slideY(begin: 0.1, end: 0),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => Navigator.popUntil(
                          context,
                          (route) => route.isFirst,
                        ),
                        child: Text(
                          'Back to Dashboard',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ).animate().fadeIn(delay: 1000.ms),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApiFeedbackCard extends StatelessWidget {
  final FeedbackPayload feedback;
  final bool isDark;

  const _ApiFeedbackCard({required this.feedback, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final sections = <Widget>[
      Row(
        children: [
          Icon(Iconsax.cpu, color: AppColors.primary, size: 24),
          const SizedBox(width: 12),
          Text(
            'Model feedback',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
      const SizedBox(height: 16),
    ];

    void addBlock(String title, String body) {
      if (body.trim().isEmpty) return;
      sections.addAll([
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          body,
          style: TextStyle(
            height: 1.5,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
      ]);
    }

    addBlock('Learning plan', feedback.learningPlan);
    addBlock('Alignment', feedback.alignmentIssues);
    addBlock('Spacing', feedback.spacingIssues);
    addBlock('Notes', feedback.fullText);

    if (feedback.dysgraphicWords.isNotEmpty) {
      sections.addAll([
        Text(
          'Words to practice',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: isDark ? AppColors.darkTextPrimary : Colors.black,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: feedback.dysgraphicWords
              .map(
                (w) => Chip(
                  label: Text(
                    w,
                    style: TextStyle(
                      color: isDark ? AppColors.darkTextPrimary : Colors.black,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 14),
      ]);
    }

    if (feedback.spellingErrors.isNotEmpty) {
      sections.addAll([
        Text(
          'Spelling',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        ...feedback.spellingErrors.map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Iconsax.tick_circle, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    e,
                    style: TextStyle(
                      height: 1.4,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ]);
    }

    if (sections.length <= 2) {
      return const SizedBox.shrink();
    }

    return AnimatedCard(
      animationDelay: 650,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: sections,
      ),
    );
  }
}

class _RecommendationItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color color;

  const _RecommendationItem({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: isDark ? AppColors.darkTextPrimary : Colors.black,
                  ),
                ),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
