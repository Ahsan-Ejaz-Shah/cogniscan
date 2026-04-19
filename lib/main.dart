import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/email_verification_screen.dart';
import 'screens/dashboard/main_shell.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase with error handling
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
    // Continue without Firebase for development/testing
  }

  // Set preferred orientations (only on mobile platforms)
  try {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  } catch (e) {
    // Ignore orientation errors on web
  }

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const CogniScanApp());
}

class CogniScanApp extends StatelessWidget {
  const CogniScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: Consumer2<ThemeProvider, AuthProvider>(
        builder: (context, themeProvider, authProvider, _) {
          return MaterialApp(
            title: 'CogniScan',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            home: _AuthWrapper(authProvider: authProvider),
          );
        },
      ),
    );
  }
}

class _AuthWrapper extends StatelessWidget {
  final AuthProvider authProvider;

  const _AuthWrapper({required this.authProvider});

  @override
  Widget build(BuildContext context) {
    // Listen to auth state changes and rebuild when user state changes
    return ListenableBuilder(
      listenable: authProvider,
      builder: (context, _) {
        // Keep Firebase session after signup; gate app until email is verified.
        if (authProvider.firebaseUser != null &&
            !authProvider.firebaseUser!.emailVerified) {
          return const EmailVerificationScreen();
        }
        if (authProvider.canAccessApp) {
          return MainShell(user: authProvider.user!);
        }
        return const LoginScreen();
      },
    );
  }
}
