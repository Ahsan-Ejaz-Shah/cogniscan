import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Set on each [signInWithEmail] / [registerWithEmail] after [User.reload] (native [currentUser] may lag).
  bool _lastCredentialEmailVerified = false;
  bool get lastCredentialEmailVerified => _lastCredentialEmailVerified;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Auth state changes stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Refreshes [User.emailVerified] and other fields from the server.
  Future<void> reloadCurrentUser() async {
    await _auth.currentUser?.reload();
  }

  /// Used when Firestore profile cannot be read but Firebase session is valid.
  UserModel minimalProfileFromFirebaseUser(User u) =>
      _minimalUserFromFirebaseUser(u);

  UserModel _minimalUserFromFirebaseUser(User u) {
    return UserModel(
      uid: u.uid,
      email: (u.email ?? '').trim(),
      fullName: (u.displayName?.trim().isNotEmpty ?? false)
          ? u.displayName!.trim()
          : 'User',
      role: UserRole.parent,
      createdAt: DateTime.now(),
      lastLoginAt: DateTime.now(),
      isActive: true,
      isApproved: true,
    );
  }

  // Sign in with email and password
  Future<UserModel?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (result.user != null) {
        // [User.reload] updates this instance in place. On Android, [_auth.currentUser] can stay
        // null briefly after reload while native auth is already signed in — do not use it here.
        final user = result.user!;
        await user.reload();
        _lastCredentialEmailVerified = user.emailVerified;

        if (!user.emailVerified) {
          // Keep the Firebase session so [SessionRouter] can show [EmailVerificationScreen].
          UserModel? profile;
          for (var attempt = 0; attempt < 3; attempt++) {
            profile = await getUserData(user.uid);
            if (profile != null) break;
            await Future<void>.delayed(const Duration(milliseconds: 100));
          }
          if (profile != null) return profile;
          return _minimalUserFromFirebaseUser(user);
        }

        // Update last login
        try {
          await _firestore.collection('users').doc(user.uid).update({
            'lastLoginAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          debugPrint('Could not update last login: $e');
        }

        // Token/rules can lag right after auth; retry briefly before falling back to minimal profile.
        UserModel? profile;
        for (var attempt = 0; attempt < 5; attempt++) {
          profile = await getUserData(user.uid);
          if (profile != null) break;
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        if (profile != null) return profile;

        // Firestore missing or permission denied — still keep session for email verification / gate.
        debugPrint(
          'signInWithEmail: using minimal profile (Firestore read failed or no doc).',
        );
        return _minimalUserFromFirebaseUser(user);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      if (e is String) rethrow;
      debugPrint('Sign in error: $e');
      throw 'Authentication failed. Please check your credentials.';
    }
  }

  // Register with email and password
  Future<UserModel?> registerWithEmail({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
    String? phoneNumber,
  }) async {
    try {
      final UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (result.user != null) {
        final cred = result.user!;
        await cred.reload();

        // Create user model (psychiatrists start unapproved until admin approves.)
        final userModel = UserModel(
          uid: cred.uid,
          email: email.trim(),
          fullName: fullName.trim(),
          phoneNumber: phoneNumber,
          role: role,
          createdAt: DateTime.now(),
          lastLoginAt: DateTime.now(),
          isActive: true,
          isApproved: role != UserRole.psychiatrist,
        );

        // Save to Firestore
        await _firestore
            .collection('users')
            .doc(cred.uid)
            .set(userModel.toFirestore());

        // Update display name
        await cred.updateDisplayName(fullName);

        // Firebase does not send verification mail automatically; must request it.
        try {
          await cred.sendEmailVerification();
        } on FirebaseAuthException catch (e) {
          debugPrint('sendEmailVerification failed: ${e.code} — ${e.message}');
        }

        await cred.reload();
        _lastCredentialEmailVerified = cred.emailVerified;

        return userModel;
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      debugPrint('Registration error: $e');
      throw 'Registration failed. Please try again.';
    }
  }

  // Get user data from Firestore
  Future<UserModel?> getUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      debugPrint('Error getting user data: $e');
      return null;
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    required String uid,
    String? fullName,
    String? phoneNumber,
    String? profileImageUrl,
    Map<String, dynamic>? additionalInfo,
  }) async {
    try {
      final Map<String, dynamic> updateData = {};

      if (fullName != null) updateData['fullName'] = fullName;
      if (phoneNumber != null) updateData['phoneNumber'] = phoneNumber;
      if (profileImageUrl != null) {
        updateData['profileImageUrl'] = profileImageUrl;
      }
      if (additionalInfo != null) updateData['additionalInfo'] = additionalInfo;

      if (updateData.isNotEmpty) {
        await _firestore.collection('users').doc(uid).update(updateData);
      }
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  // Link child to parent
  Future<void> linkChildToParent({
    required String parentId,
    required String childId,
  }) async {
    try {
      // Update parent's linkedChildrenIds
      await _firestore.collection('users').doc(parentId).update({
        'linkedChildrenIds': FieldValue.arrayUnion([childId]),
      });

      // Update child's linkedParentId
      await _firestore.collection('users').doc(childId).update({
        'linkedParentId': parentId,
      });
    } catch (e) {
      throw Exception('Failed to link child: $e');
    }
  }

  // Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Resend verification email for the signed-in user (e.g. after a failed first attempt).
  Future<void> sendEmailVerificationForCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw 'You must be signed in to resend the verification email.';
    }
    if (user.emailVerified) {
      throw 'This email is already verified.';
    }
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Delete account
  Future<void> deleteAccount() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        // Delete user data from Firestore
        await _firestore.collection('users').doc(user.uid).delete();
        // Delete auth account
        await user.delete();
      }
    } catch (e) {
      throw Exception('Failed to delete account: $e');
    }
  }

  // Handle Firebase Auth exceptions
  String _handleAuthException(FirebaseAuthException e) {
    debugPrint('FirebaseAuthException: ${e.code} - ${e.message}');
    switch (e.code) {
      case 'weak-password':
        return 'The password provided is too weak (min 6 characters).';
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'user-not-found':
        return 'No user found for this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'operation-not-allowed':
        return 'Email/password accounts are not enabled. Please enable in Firebase Console.';
      case 'invalid-credential':
        return 'Invalid credentials. Please check your email and password.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }

  // Get users by role (for admin)
  Stream<List<UserModel>> getUsersByRole(UserRole role) {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: role.name)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList(),
        );
  }

  // Approve psychiatrist (admin only)
  Future<void> approvePsychiatrist(String uid) async {
    await _firestore.collection('users').doc(uid).update({'isApproved': true});
  }

  // Reject psychiatrist (admin only) - deactivate account
  Future<void> rejectPsychiatrist(String uid) async {
    await _firestore.collection('users').doc(uid).update({'isActive': false});
  }

  // Get linked children for parent
  Future<List<UserModel>> getLinkedChildren(String parentId) async {
    final parentDoc = await _firestore.collection('users').doc(parentId).get();
    if (!parentDoc.exists) return [];

    final parentData = parentDoc.data()!;
    final childrenIds = parentData['linkedChildrenIds'] as List<dynamic>?;

    if (childrenIds == null || childrenIds.isEmpty) return [];

    final children = <UserModel>[];
    for (final childId in childrenIds) {
      final childDoc = await _firestore.collection('users').doc(childId).get();
      if (childDoc.exists) {
        children.add(UserModel.fromFirestore(childDoc));
      }
    }
    return children;
  }
}
