import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

/// Error with a code understood by `S.authError`.
class AuthException implements Exception {
  AuthException(this.code);
  final String code;

  @override
  String toString() => 'AuthException($code)';
}

/// Sign-in with Firebase Auth (email/password). The profile (name, phone,
/// role) lives in Firestore at `users/{uid}`.
class AuthRepository {
  AuthRepository(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  /// Emits the signed-in uid, or null when signed out.
  Stream<String?> authStateChanges() => _auth.authStateChanges().map((u) => u?.uid);

  Future<void> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    } on FirebaseAuthException catch (e) {
      throw AuthException(e.code);
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String phone = '',
  }) async {
    final mail = email.trim();
    if (!mail.contains('@') || !mail.contains('.')) throw AuthException('invalid-email');
    if (password.length < 6) throw AuthException('weak-password');

    final UserCredential cred;
    try {
      cred = await _auth.createUserWithEmailAndPassword(email: mail, password: password);
    } on FirebaseAuthException catch (e) {
      throw AuthException(e.code);
    }

    final user = cred.user!;
    final profile = AppUser(
      uid: user.uid,
      name: name.trim(),
      email: mail,
      role: role,
      phone: phone.trim(),
    );
    try {
      await _userDoc(user.uid).set({
        ...profile.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Without a profile the app cannot know the role and would wait on the
      // splash screen forever, so undo the account and let the user retry.
      try {
        await user.delete();
      } catch (_) {
        await _auth.signOut();
      }
      throw AuthException('profile-save-failed');
    }

    // Not required by the app; makes the name visible in the Firebase console.
    try {
      await user.updateDisplayName(profile.name);
    } catch (_) {}
  }

  Future<void> signOut() => _auth.signOut();

  Stream<AppUser?> watchProfile(String uid) => _userDoc(uid).snapshots().map(
        (s) => s.exists ? AppUser.fromMap(uid, s.data()!) : null,
      );
}
