import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../screens/auth/email_verification_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/dashboard/main_shell.dart';

/// Routes the app from [AuthProvider] only (no separate Firebase listeners here).
class SessionRouter extends StatefulWidget {
  const SessionRouter({super.key});

  @override
  State<SessionRouter> createState() => _SessionRouterState();
}

class _SessionRouterState extends State<SessionRouter> {
  String? _bootstrapUid;
  StreamSubscription<User?>? _authUiSub;

  @override
  void initState() {
    super.initState();
    // Rebuild when native auth updates even if [ChangeNotifier] did not fire for that frame.
    _authUiSub = FirebaseAuth.instance.authStateChanges().listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _authUiSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final fb = auth.firebaseUser;

    // Prefer dashboard as soon as profile + gate allow — avoids falling through to [LoginScreen]
    // when [currentUser] is briefly null but [_user] and [_sessionEmailVerified] are already set.
    if (auth.canAccessApp && auth.user != null) {
      return MainShell(user: auth.user!);
    }

    if (auth.isAuthenticated && auth.needsEmailVerification) {
      return const EmailVerificationScreen();
    }

    if (fb != null && !auth.emailVerifiedForGate) {
      _bootstrapUid = null;
      return const EmailVerificationScreen();
    }

    if (fb == null && !auth.isAuthenticated) {
      _bootstrapUid = null;
      return const LoginScreen();
    }

    if (fb != null && auth.emailVerifiedForGate && auth.user == null) {
      if (_bootstrapUid != fb.uid) {
        _bootstrapUid = fb.uid;
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!context.mounted) return;
          await context.read<AuthProvider>().syncFirebaseSessionFromServer();
          if (mounted) setState(() {});
        });
      }
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    _bootstrapUid = null;
    return const LoginScreen();
  }
}
