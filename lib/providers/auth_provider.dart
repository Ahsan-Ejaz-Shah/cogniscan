import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  UserModel? _user;
  bool _isLoading = false;
  String? _error;

  /// True while [signIn] / [register] run so [authStateChanges] does not clear [_user]
  /// on transient null emissions during [reload] / token refresh.
  bool _credentialFlowActive = false;

  /// Last known email verification from Firebase after [reload] (covers brief [currentUser] null).
  bool _sessionEmailVerified = false;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;

  /// Prefer the plugin singleton — it can briefly disagree with [AuthService]'s cached view.
  User? get firebaseUser =>
      _authService.currentUser ?? FirebaseAuth.instance.currentUser;

  /// Must treat [_sessionEmailVerified] as authoritative when the live [User] is stale: right after
  /// sign-in, [currentUser.emailVerified] can still be false for a frame even though [reload] on
  /// the credential already returned true (Android / token lag).
  bool get emailVerifiedForGate {
    return _sessionEmailVerified ||
        (firebaseUser?.emailVerified ?? false);
  }

  /// Signed in with Firebase but email link not confirmed yet.
  bool get needsEmailVerification {
    if (!isAuthenticated) return false;
    return !emailVerifiedForGate;
  }

  /// Firestore profile loaded and verified email.
  bool get canAccessApp {
    if (_user == null) return false;
    return emailVerifiedForGate;
  }

  AuthProvider() {
    _init();
    Future.microtask(() async {
      try {
        if (_authService.currentUser != null) {
          await syncFirebaseSessionFromServer();
        }
      } catch (e) {
        debugPrint('Auth cold bootstrap: $e');
      }
    });
  }

  Future<void> _init() async {
    try {
      _authService.authStateChanges.listen((User? firebaseUser) async {
        // Ignore stream during [signIn]/[register] — concurrent [_loadUserData] can clear [_user]
        // while [_user] is still null, then race the assignment from [signInWithEmail].
        if (_credentialFlowActive) {
          return;
        }
        if (firebaseUser != null) {
          // Avoid racing [signIn]/[register]: they assign [_user] then [syncFirebaseSessionFromServer].
          if (_user?.uid == firebaseUser.uid) {
            return;
          }
          await _loadUserData(firebaseUser.uid);
        } else {
          // [authStateChanges] often emits [null] during [User.reload]. Do **not** clear [_user]
          // here — only [signOut] ends the app session. Recover if native [currentUser] persists.
          final stillSignedIn = _authService.currentUser;
          if (stillSignedIn != null) {
            if (_user?.uid != stillSignedIn.uid) {
              await _loadUserData(stillSignedIn.uid);
            }
          }
        }
      });
    } catch (e) {
      debugPrint('Auth state listener error: $e');
      _user = null;
      notifyListeners();
    }
  }

  Future<void> _loadUserData(String uid) async {
    try {
      final loaded = await _authService.getUserData(uid);
      if (loaded != null) {
        _user = loaded;
      } else if (_user?.uid != uid) {
        _user = null;
      }
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      if (_user?.uid != uid) {
        _user = null;
      }
      notifyListeners();
    }
  }

  /// Signs in and syncs the session. Avoid the anti-patterns of: (1) clearing [_user] whenever
  /// [authStateChanges] emits null — that races [User.reload]; (2) gating the dashboard only on
  /// [firebaseUser?.emailVerified] — [currentUser] can be null briefly right after sign-in on Android.
  Future<bool> signIn({required String email, required String password}) async {
    _credentialFlowActive = true;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _authService.signInWithEmail(
        email: email,
        password: password,
      );
      if (_user != null) {
        // [currentUser] can lag; gate must not depend on it alone after a successful credential sign-in.
        _sessionEmailVerified = _authService.lastCredentialEmailVerified;
      }
      await syncFirebaseSessionFromServer();
      return _user != null;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _credentialFlowActive = false;
      _isLoading = false;
      notifyListeners();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
    String? phoneNumber,
  }) async {
    _credentialFlowActive = true;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _authService.registerWithEmail(
        email: email,
        password: password,
        fullName: fullName,
        role: role,
        phoneNumber: phoneNumber,
      );
      if (_user != null) {
        _sessionEmailVerified = _authService.lastCredentialEmailVerified;
      }
      await syncFirebaseSessionFromServer();
      return _user != null;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _credentialFlowActive = false;
      _isLoading = false;
      notifyListeners();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });
    }
  }

  /// Reloads Firebase [User] (e.g. [emailVerified]) and refreshes Firestore profile into [_user].
  Future<void> syncFirebaseSessionFromServer() async {
    await _authService.reloadCurrentUser();
    User? cu = _authService.currentUser;
    // After sign-in, [currentUser] can lag behind native auth for a short time on Android.
    for (var i = 0; i < 40 && cu == null && _user != null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      cu = _authService.currentUser;
    }
    if (cu != null) {
      try {
        await cu.reload();
      } catch (_) {}
      _sessionEmailVerified = cu.emailVerified;
    }
    final uid = cu?.uid ?? _user?.uid;
    if (uid != null) {
      await _loadUserData(uid);
    }
    final cu2 = _authService.currentUser;
    if (cu2 != null) {
      _sessionEmailVerified = cu2.emailVerified;
    }
    if (cu2 != null && cu2.emailVerified && _user == null) {
      _user = _authService.minimalProfileFromFirebaseUser(cu2);
    }
    notifyListeners();
  }

  Future<bool> sendPasswordReset(String email) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _authService.sendPasswordResetEmail(email);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Reloads the Firebase user from the server (updates [User.emailVerified]) and refreshes Firestore profile.
  Future<bool> refreshEmailVerificationFromServer() async {
    if (firebaseUser?.uid == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await syncFirebaseSessionFromServer();
      final verified = _authService.currentUser?.emailVerified ?? false;
      _isLoading = false;
      notifyListeners();
      return verified;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> resendEmailVerification() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _authService.sendEmailVerificationForCurrentUser();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? profileImageUrl,
  }) async {
    if (_user == null) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _authService.updateUserProfile(
        uid: _user!.uid,
        fullName: fullName,
        phoneNumber: phoneNumber,
        profileImageUrl: profileImageUrl,
      );

      // Reload user data
      await _loadUserData(_user!.uid);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _credentialFlowActive = true;
    try {
      await _authService.signOut();
      _user = null;
      _sessionEmailVerified = false;
      notifyListeners();
    } finally {
      _credentialFlowActive = false;
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
