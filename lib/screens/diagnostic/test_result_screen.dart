import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/animated_card.dart';
import '../../models/test_result_model.dart';
import '../../providers/auth_provider.dart';
import '../exercises/exercises_screen.dart';
import '../appointments/appointments_screen.dart';

class TestResultScreen extends StatelessWidget {
  // Can be initialized with direct values OR a resultId to fetch from Firestore
  final String? testType;
  final double? score;
  final String? resultId;

  const TestResultScreen({
    super.key,
    this.testType,
    this.score,
    this.resultId,
  }) : assert(resultId != null || (testType != null && score != null),
            'Either resultId or both testType and score must be provided');

  @override
  Widget build(BuildContext context) {
    // If we have a resultId, fetch from Firestore
    if (resultId != null) {
      return _buildWithFirestore(context);
    }
    // Otherwise use direct values
    return _buildResultScreen(context, testType!, score!);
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
          .doc(resultId)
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

        return _buildResultScreen(context, fetchedTestType, fetchedScore);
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
                Icon(
                  Iconsax.warning_2,
                  size: 64,
                  color: AppColors.error,
                ),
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

  Widget _buildResultScreen(BuildContext context, String type, double scoreValue) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
        severityDescription = 'The analysis shows no significant signs of learning difficulties. Continue with regular practice to maintain progress.';
        break;
      case SeverityLevel.mild:
        severityDescription = 'Minor indicators were detected. Targeted exercises can help address these areas effectively.';
        break;
      case SeverityLevel.moderate:
        severityDescription = 'Some significant indicators were found. A combination of exercises and professional guidance is recommended.';
        break;
      case SeverityLevel.severe:
        severityDescription = 'Significant indicators were detected. We strongly recommend consulting with a specialist for personalized support.';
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
                          color: isDark ? AppColors.darkSurface : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Iconsax.arrow_left,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Test Results',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Share feature coming soon!'),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        );
                      },
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurface : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Iconsax.share,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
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
                      ).animate().scale(delay: 200.ms, curve: Curves.elasticOut),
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
                      ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2, end: 0),
                      const SizedBox(height: 16),
                      Text(
                        testTitle,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      ).animate().fadeIn(delay: 500.ms),
                      const SizedBox(height: 32),
                      // Description Card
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
                              severityDescription,
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                                height: 1.6,
                              ),
                            ),
                          ],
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
                              description: 'Complete daily exercises to improve skills',
                              color: AppColors.success,
                            ),
                            if (severity != SeverityLevel.none) ...[
                              _RecommendationItem(
                                icon: Iconsax.calendar_1,
                                title: 'Schedule Consultation',
                                description: 'Meet with a specialist for guidance',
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
                            MaterialPageRoute(builder: (_) => const ExercisesScreen()),
                          );
                        },
                        icon: Iconsax.activity,
                      ).animate().fadeIn(delay: 800.ms).slideY(begin: 0.1, end: 0),
                      const SizedBox(height: 16),
                      CustomButton(
                        text: 'Book Consultation',
                        type: ButtonType.outlined,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const AppointmentsScreen()),
                          );
                        },
                        icon: Iconsax.calendar_1,
                      ).animate().fadeIn(delay: 900.ms).slideY(begin: 0.1, end: 0),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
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
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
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
