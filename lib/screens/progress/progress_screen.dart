import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/animated_card.dart';
import '../../providers/auth_provider.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  String _selectedPeriod = 'Week';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = context.watch<AuthProvider>().user;
    final showBack = Navigator.of(context).canPop();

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
              // Header (back only when pushed, e.g. from dashboard — not as bottom-nav tab)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    children: [
                      if (showBack) ...[
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurface
                                  : AppColors.surface,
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
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ).animate().fadeIn().scale(),
                        const SizedBox(width: 16),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Progress',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ).animate().fadeIn().slideX(begin: -0.1, end: 0),
                            const SizedBox(height: 4),
                            Text(
                                  'Track your learning journey',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.textSecondary,
                                      ),
                                )
                                .animate()
                                .fadeIn(delay: 100.ms)
                                .slideX(begin: -0.1, end: 0),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Period Selector
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: ['Week', 'Month', 'Year'].map((period) {
                      final isSelected = _selectedPeriod == period;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedPeriod = period),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary
                                  : (isDark
                                        ? AppColors.darkSurface
                                        : AppColors.surface),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: AppColors.primary.withOpacity(
                                          0.3,
                                        ),
                                        blurRadius: 10,
                                        offset: const Offset(0, 5),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Center(
                              child: Text(
                                period,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : (isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.textSecondary),
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ).animate().fadeIn(delay: 200.ms),
              ),

              // Overall Progress Card - Dynamic
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: user == null
                      ? _buildEmptyProgressCard()
                      : StreamBuilder<DocumentSnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .doc(user.uid)
                              .collection('progress')
                              .doc('current')
                              .snapshots(),
                          builder: (context, snapshot) {
                            double progress = 0.0;
                            int change = 0;
                            String message =
                                'Start taking tests to track progress!';

                            if (snapshot.hasData && snapshot.data!.exists) {
                              final data =
                                  snapshot.data!.data()
                                      as Map<String, dynamic>?;
                              if (data != null) {
                                progress =
                                    (data['overallProgress'] ?? 0.0)
                                        .toDouble() /
                                    100;
                                change = data['weeklyChange'] ?? 0;
                                if (progress > 0.7) {
                                  message = 'Great improvement!';
                                } else if (progress > 0.4) {
                                  message = 'Good progress!';
                                } else if (progress > 0) {
                                  message = 'Keep going!';
                                }
                              }
                            }

                            return GradientCard(
                              gradient: AppColors.primaryGradient,
                              animationDelay: 300,
                              padding: const EdgeInsets.all(24),
                              child: Row(
                                children: [
                                  CircularPercentIndicator(
                                    radius: 50,
                                    lineWidth: 10,
                                    percent: progress.clamp(0.0, 1.0),
                                    center: Text(
                                      '${(progress * 100).round()}%',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                      ),
                                    ),
                                    progressColor: Colors.white,
                                    backgroundColor: Colors.white.withOpacity(
                                      0.2,
                                    ),
                                    circularStrokeCap: CircularStrokeCap.round,
                                  ),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Overall Progress',
                                          style: TextStyle(
                                            color: Colors.white.withOpacity(
                                              0.9,
                                            ),
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          message,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Icon(
                                              change >= 0
                                                  ? Iconsax.arrow_up_1
                                                  : Iconsax.arrow_down,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${change >= 0 ? '+' : ''}$change% from last $_selectedPeriod',
                                              style: TextStyle(
                                                color: Colors.white.withOpacity(
                                                  0.9,
                                                ),
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ),

              // Stats Grid - Dynamic
              SliverToBoxAdapter(
                child: user == null
                    ? const SizedBox.shrink()
                    : StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .doc(user.uid)
                            .collection('stats')
                            .doc('summary')
                            .snapshots(),
                        builder: (context, snapshot) {
                          int testsTaken = 0;
                          int exercises = 0;
                          int totalPoints = 0;
                          int streak = 0;

                          if (snapshot.hasData && snapshot.data!.exists) {
                            final data =
                                snapshot.data!.data() as Map<String, dynamic>?;
                            if (data != null) {
                              testsTaken = data['testsTaken'] ?? 0;
                              exercises = data['exercisesDone'] ?? 0;
                              totalPoints = data['totalPoints'] ?? 0;
                              streak = data['streak'] ?? 0;
                            }
                          }

                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _StatCard(
                                        title: 'Tests Taken',
                                        value: testsTaken.toString(),
                                        icon: Iconsax.document_text,
                                        color: AppColors.studentColor,
                                        delay: 400,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: _StatCard(
                                        title: 'Exercises',
                                        value: exercises.toString(),
                                        icon: Iconsax.activity,
                                        color: AppColors.success,
                                        delay: 500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _StatCard(
                                        title: 'Total Points',
                                        value: totalPoints > 999
                                            ? '${(totalPoints / 1000).toStringAsFixed(1)}k'
                                            : totalPoints.toString(),
                                        icon: Iconsax.star1,
                                        color: AppColors.warning,
                                        delay: 600,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: _StatCard(
                                        title: 'Streak',
                                        value: '$streak days',
                                        icon: Iconsax.flash_1,
                                        color: AppColors.secondary,
                                        delay: 700,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),

              // Progress Chart Title
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: Text(
                    'Progress Over Time',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ).animate().fadeIn(delay: 800.ms),
                ),
              ),

              // Progress Chart - Dynamic
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: user == null
                      ? _buildEmptyChartCard(isDark)
                      : StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .doc(user.uid)
                              .collection('progress')
                              .orderBy('date', descending: true)
                              .limit(7)
                              .snapshots(),
                          builder: (context, snapshot) {
                            List<FlSpot> spots = [];

                            if (snapshot.hasData &&
                                snapshot.data!.docs.isNotEmpty) {
                              final docs = snapshot.data!.docs.reversed
                                  .toList();
                              for (int i = 0; i < docs.length; i++) {
                                final data =
                                    docs[i].data() as Map<String, dynamic>;
                                final value = (data['value'] ?? 0.0).toDouble();
                                spots.add(FlSpot(i.toDouble(), value));
                              }
                            }

                            if (spots.isEmpty) {
                              return _buildEmptyChartCard(isDark);
                            }

                            return AnimatedCard(
                              animationDelay: 900,
                              padding: const EdgeInsets.all(20),
                              child: SizedBox(
                                height: 200,
                                child: LineChart(
                                  LineChartData(
                                    gridData: FlGridData(
                                      show: true,
                                      drawVerticalLine: false,
                                      horizontalInterval: 25,
                                      getDrawingHorizontalLine: (value) {
                                        return FlLine(
                                          color:
                                              (isDark
                                                      ? AppColors
                                                            .darkSurfaceVariant
                                                      : AppColors
                                                            .surfaceVariant)
                                                  .withOpacity(0.5),
                                          strokeWidth: 1,
                                        );
                                      },
                                    ),
                                    titlesData: FlTitlesData(
                                      show: true,
                                      bottomTitles: AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: true,
                                          reservedSize: 30,
                                          getTitlesWidget: (value, meta) {
                                            const days = [
                                              'M',
                                              'T',
                                              'W',
                                              'T',
                                              'F',
                                              'S',
                                              'S',
                                            ];
                                            if (value.toInt() >= 0 &&
                                                value.toInt() < days.length) {
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 8,
                                                ),
                                                child: Text(
                                                  days[value.toInt()],
                                                  style: TextStyle(
                                                    color: isDark
                                                        ? AppColors
                                                              .darkTextTertiary
                                                        : AppColors
                                                              .textTertiary,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              );
                                            }
                                            return const Text('');
                                          },
                                        ),
                                      ),
                                      leftTitles: const AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: false,
                                        ),
                                      ),
                                      topTitles: const AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: false,
                                        ),
                                      ),
                                      rightTitles: const AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: false,
                                        ),
                                      ),
                                    ),
                                    borderData: FlBorderData(show: false),
                                    minX: 0,
                                    maxX: 6,
                                    minY: 0,
                                    maxY: 100,
                                    lineBarsData: [
                                      LineChartBarData(
                                        spots: spots,
                                        isCurved: true,
                                        gradient: AppColors.primaryGradient,
                                        barWidth: 3,
                                        isStrokeCapRound: true,
                                        dotData: FlDotData(
                                          show: true,
                                          getDotPainter:
                                              (spot, percent, barData, index) {
                                                return FlDotCirclePainter(
                                                  radius: 4,
                                                  color: AppColors.primary,
                                                  strokeWidth: 2,
                                                  strokeColor: Colors.white,
                                                );
                                              },
                                        ),
                                        belowBarData: BarAreaData(
                                          show: true,
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              AppColors.primary.withOpacity(
                                                0.3,
                                              ),
                                              AppColors.primary.withOpacity(
                                                0.0,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),

              // Skill Breakdown Title
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: Text(
                    'Skill Breakdown',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ).animate().fadeIn(delay: 1000.ms),
                ),
              ),

              // Skill Breakdown - Dynamic
              SliverToBoxAdapter(
                child: user == null
                    ? _buildEmptySkillsCard(isDark)
                    : StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .doc(user.uid)
                            .collection('skills')
                            .doc('breakdown')
                            .snapshots(),
                        builder: (context, snapshot) {
                          double writing = 0.0;
                          double reading = 0.0;
                          double cognitive = 0.0;
                          double motor = 0.0;

                          if (snapshot.hasData && snapshot.data!.exists) {
                            final data =
                                snapshot.data!.data() as Map<String, dynamic>?;
                            if (data != null) {
                              writing =
                                  (data['writing'] ?? 0.0).toDouble() / 100;
                              reading =
                                  (data['reading'] ?? 0.0).toDouble() / 100;
                              cognitive =
                                  (data['cognitive'] ?? 0.0).toDouble() / 100;
                              motor = (data['motor'] ?? 0.0).toDouble() / 100;
                            }
                          }

                          if (writing == 0 &&
                              reading == 0 &&
                              cognitive == 0 &&
                              motor == 0) {
                            return _buildEmptySkillsCard(isDark);
                          }

                          return Column(
                            children: [
                              _SkillProgressCard(
                                title: 'Writing Skills',
                                progress: writing,
                                color: AppColors.studentColor,
                                delay: 1100,
                              ),
                              _SkillProgressCard(
                                title: 'Reading Comprehension',
                                progress: reading,
                                color: AppColors.accent,
                                delay: 1200,
                              ),
                              _SkillProgressCard(
                                title: 'Cognitive Abilities',
                                progress: cognitive,
                                color: AppColors.psychiatristColor,
                                delay: 1300,
                              ),
                              _SkillProgressCard(
                                title: 'Motor Control',
                                progress: motor,
                                color: AppColors.secondary,
                                delay: 1400,
                              ),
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

  Widget _buildEmptyProgressCard() {
    return GradientCard(
      gradient: AppColors.primaryGradient,
      animationDelay: 300,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(Iconsax.chart_2, size: 48, color: Colors.white.withOpacity(0.8)),
          const SizedBox(height: 16),
          const Text(
            'No progress yet',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Complete tests and exercises to track your progress!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyChartCard(bool isDark) {
    return AnimatedCard(
      animationDelay: 900,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(
            Iconsax.chart_1,
            size: 48,
            color: isDark ? AppColors.darkTextTertiary : AppColors.textTertiary,
          ),
          const SizedBox(height: 16),
          Text(
            'No data to display',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your progress chart will appear here once you start taking tests',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: isDark
                  ? AppColors.darkTextTertiary
                  : AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySkillsCard(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: AnimatedCard(
        animationDelay: 1100,
        child: Column(
          children: [
            Icon(
              Iconsax.cpu,
              size: 48,
              color: isDark
                  ? AppColors.darkTextTertiary
                  : AppColors.textTertiary,
            ),
            const SizedBox(height: 16),
            Text(
              'Skills not assessed yet',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Complete exercises to see your skill breakdown',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: isDark
                    ? AppColors.darkTextTertiary
                    : AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final int delay;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedCard(
      animationDelay: delay,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).brightness == Brightness.dark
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

class _SkillProgressCard extends StatelessWidget {
  final String title;
  final double progress;
  final Color color;
  final int delay;

  const _SkillProgressCard({
    required this.title,
    required this.progress,
    required this.color,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: AnimatedCard(
        animationDelay: delay,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '${(progress * 100).round()}%',
                  style: TextStyle(fontWeight: FontWeight.bold, color: color),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                backgroundColor: color.withAlpha(25),
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
