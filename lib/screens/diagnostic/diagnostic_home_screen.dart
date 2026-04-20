import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/animated_card.dart';
import '../../providers/auth_provider.dart';
import '../../services/test_result_firestore_service.dart';
import 'take_test_screen.dart';
import 'test_result_screen.dart';

class DiagnosticHomeScreen extends StatelessWidget {
  const DiagnosticHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark
              ? AppColors.darkBackgroundGradient
              : AppColors.backgroundGradient,
        ),
        child: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Header with Back Button
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    children: [
                      // Back Button
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkSurface : AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Icon(
                            Iconsax.arrow_left,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          ),
                        ),
                      ).animate().fadeIn().scale(),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Diagnostic Tests',
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ).animate().fadeIn().slideX(begin: -0.1, end: 0),
                            const SizedBox(height: 4),
                            Text(
                              'Take assessments to identify learning difficulties',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.textSecondary,
                                  ),
                            ).animate().fadeIn(delay: 100.ms).slideX(begin: -0.1, end: 0),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Test Cards
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      _TestCard(
                        title: 'Initial Screening',
                        description: 'Quick assessment to identify potential learning difficulties',
                        duration: '5-10 min',
                        icon: Iconsax.document_text,
                        gradient: AppColors.primaryGradient,
                        features: const [
                          'Basic handwriting analysis',
                          'Pattern recognition',
                          'Quick results',
                        ],
                        delay: 200,
                        onStart: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const TakeTestScreen(testType: 'initial'),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      _TestCard(
                        title: 'Dyslexia Test',
                        description: 'Comprehensive assessment for reading and writing difficulties',
                        duration: '15-20 min',
                        icon: Iconsax.book_1,
                        gradient: AppColors.cardGradient2,
                        features: const [
                          'Reading comprehension',
                          'Word recognition',
                          'Phonological awareness',
                          'Visual processing',
                        ],
                        delay: 300,
                        onStart: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const TakeTestScreen(testType: 'dyslexia'),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      _TestCard(
                        title: 'Dysgraphia Test',
                        description: 'Detailed handwriting analysis using AI',
                        duration: '10-15 min',
                        icon: Iconsax.edit,
                        gradient: AppColors.cardGradient3,
                        features: const [
                          'Handwriting sample analysis',
                          'Letter formation',
                          'Spacing and alignment',
                          'Writing speed assessment',
                        ],
                        delay: 400,
                        onStart: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const TakeTestScreen(testType: 'dysgraphia'),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // Previous Results Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Previous Results',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      TextButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('All test results displayed below'),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          );
                        },
                        child: Text(
                          'View All',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ).animate().fadeIn(delay: 500.ms),
                ),
              ),

              // Previous Results - Dynamic from Firestore
              SliverToBoxAdapter(
                child: user == null
                    ? _buildEmptyResultsCard(isDark)
                    : StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .doc(user.uid)
                            .collection('test_results')
                            .orderBy('date', descending: true)
                            .limit(5)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }

                          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                            return _buildEmptyResultsCard(isDark);
                          }

                          return Column(
                            children: [
                              ...snapshot.data!.docs.asMap().entries.map((entry) {
                                final index = entry.key;
                                final doc = entry.value;
                                final data = doc.data() as Map<String, dynamic>;
                                final date = (data['date'] as Timestamp?)?.toDate();
                                final score = (data['score'] ?? 0.0).toDouble();
                                
                                String severity = 'Normal';
                                Color severityColor = AppColors.success;
                                if (score > 0.7) {
                                  severity = 'Severe';
                                  severityColor = AppColors.severitySevere;
                                } else if (score > 0.5) {
                                  severity = 'Moderate';
                                  severityColor = AppColors.severityModerate;
                                } else if (score > 0.3) {
                                  severity = 'Mild';
                                  severityColor = AppColors.severityMild;
                                }

                                return _ResultCard(
                                  testName: data['testType'] ?? 'Test',
                                  date: date != null 
                                      ? '${date.day}/${date.month}/${date.year}'
                                      : 'Unknown date',
                                  severity: severity,
                                  severityColor: severityColor,
                                  score: score,
                                  delay: 600 + (index * 100),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => TestResultScreen(resultId: doc.id),
                                      ),
                                    );
                                  },
                                  onDelete: () async {
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Delete this result?'),
                                        content: const Text(
                                          'It will be removed from your saved tests.',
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
                                    if (confirmed != true || !context.mounted) return;
                                    try {
                                      await TestResultFirestoreService.deleteForUser(
                                        uid: user.uid,
                                        docId: doc.id,
                                      );
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Result deleted'),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Could not delete: $e')),
                                        );
                                      }
                                    }
                                  },
                                );
                              }),
                              const SizedBox(height: 100),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyResultsCard(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: AnimatedCard(
        animationDelay: 600,
        child: Column(
          children: [
            Icon(
              Iconsax.document_text,
              size: 48,
              color: isDark ? AppColors.darkTextTertiary : AppColors.textTertiary,
            ),
            const SizedBox(height: 16),
            Text(
              'No test results yet',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Take a diagnostic test to see your results here',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? AppColors.darkTextTertiary : AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}

class _TestCard extends StatelessWidget {
  final String title;
  final String description;
  final String duration;
  final IconData icon;
  final LinearGradient gradient;
  final List<String> features;
  final int delay;
  final VoidCallback onStart;

  const _TestCard({
    required this.title,
    required this.description,
    required this.duration,
    required this.icon,
    required this.gradient,
    required this.features,
    required this.delay,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    return GradientCard(
      gradient: gradient,
      animationDelay: delay,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Row(
                      children: [
                        Icon(
                          Iconsax.clock,
                          color: Colors.white.withOpacity(0.8),
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          duration,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            description,
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          ...features.map((feature) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      Iconsax.tick_circle,
                      color: Colors.white.withOpacity(0.9),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      feature,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onStart,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: gradient.colors.first,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Start Test',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Iconsax.arrow_right, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final String testName;
  final String date;
  final String severity;
  final Color severityColor;
  final double score;
  final int delay;
  final VoidCallback? onTap;
  final Future<void> Function()? onDelete;

  const _ResultCard({
    required this.testName,
    required this.date,
    required this.severity,
    required this.severityColor,
    required this.score,
    required this.delay,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: AnimatedCard(
        animationDelay: delay,
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: severityColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  '${(score * 100).round()}%',
                  style: TextStyle(
                    color: severityColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatTestName(testName),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    date,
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
            if (onDelete != null)
              IconButton(
                tooltip: 'Delete',
                onPressed: () => onDelete!(),
                icon: Icon(Iconsax.trash, color: AppColors.error, size: 22),
              ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: severityColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                severity,
                style: TextStyle(
                  color: severityColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTestName(String name) {
    switch (name.toLowerCase()) {
      case 'initial':
        return 'Initial Screening';
      case 'dyslexia':
        return 'Dyslexia Test';
      case 'dysgraphia':
        return 'Dysgraphia Test';
      default:
        return name;
    }
  }
}
