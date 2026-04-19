import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import '../../core/constants/app_colors.dart';
import '../../models/user_model.dart';
import 'student_dashboard.dart';
import 'parent_dashboard.dart';
import 'psychiatrist_dashboard.dart';
import 'admin_dashboard.dart';
import '../diagnostic/diagnostic_home_screen.dart';
import '../exercises/exercises_screen.dart';
import '../progress/progress_screen.dart';
import '../appointments/appointments_screen.dart';
import '../profile/profile_screen.dart';

class MainShell extends StatefulWidget {
  final UserModel user;

  const MainShell({super.key, required this.user});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  List<Widget> get _screens {
    switch (widget.user.role) {
      case UserRole.student:
        return [
          StudentDashboard(user: widget.user),
          const DiagnosticHomeScreen(),
          const ExercisesScreen(),
          const ProgressScreen(),
          ProfileScreen(user: widget.user),
        ];
      case UserRole.parent:
        return [
          ParentDashboard(user: widget.user),
          const ProgressScreen(),
          const AppointmentsScreen(),
          ProfileScreen(user: widget.user),
        ];
      case UserRole.psychiatrist:
        return [
          PsychiatristDashboard(user: widget.user),
          const AppointmentsScreen(),
          ProfileScreen(user: widget.user),
        ];
      case UserRole.admin:
        return [
          AdminDashboard(user: widget.user),
          ProfileScreen(user: widget.user),
        ];
    }
  }

  List<NavigationDestination> get _destinations {
    switch (widget.user.role) {
      case UserRole.student:
        return [
          const NavigationDestination(
            icon: Icon(Iconsax.home_2),
            selectedIcon: Icon(Iconsax.home_15),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Iconsax.document_text),
            selectedIcon: Icon(Iconsax.document_text_1),
            label: 'Tests',
          ),
          const NavigationDestination(
            icon: Icon(Iconsax.activity),
            selectedIcon: Icon(Iconsax.activity5),
            label: 'Exercises',
          ),
          const NavigationDestination(
            icon: Icon(Iconsax.chart_2),
            selectedIcon: Icon(Iconsax.chart_21),
            label: 'Progress',
          ),
          const NavigationDestination(
            icon: Icon(Iconsax.user),
            selectedIcon: Icon(Iconsax.user5),
            label: 'Profile',
          ),
        ];
      case UserRole.parent:
        return [
          const NavigationDestination(
            icon: Icon(Iconsax.home_2),
            selectedIcon: Icon(Iconsax.home_15),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Iconsax.chart_2),
            selectedIcon: Icon(Iconsax.chart_21),
            label: 'Progress',
          ),
          const NavigationDestination(
            icon: Icon(Iconsax.calendar_1),
            selectedIcon: Icon(Iconsax.calendar5),
            label: 'Appointments',
          ),
          const NavigationDestination(
            icon: Icon(Iconsax.user),
            selectedIcon: Icon(Iconsax.user5),
            label: 'Profile',
          ),
        ];
      case UserRole.psychiatrist:
        return [
          const NavigationDestination(
            icon: Icon(Iconsax.home_2),
            selectedIcon: Icon(Iconsax.home_15),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Iconsax.calendar_1),
            selectedIcon: Icon(Iconsax.calendar5),
            label: 'Appointments',
          ),
          const NavigationDestination(
            icon: Icon(Iconsax.user),
            selectedIcon: Icon(Iconsax.user5),
            label: 'Profile',
          ),
        ];
      case UserRole.admin:
        return [
          const NavigationDestination(
            icon: Icon(Iconsax.home_2),
            selectedIcon: Icon(Iconsax.home_15),
            label: 'Dashboard',
          ),
          const NavigationDestination(
            icon: Icon(Iconsax.user),
            selectedIcon: Icon(Iconsax.user5),
            label: 'Profile',
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _screens[_currentIndex],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: (isDark ? Colors.black : AppColors.textPrimary).withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) => setState(() => _currentIndex = index),
          destinations: _destinations,
          height: 70,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        ),
      ).animate().fadeIn().slideY(begin: 0.2, end: 0),
    );
  }
}


