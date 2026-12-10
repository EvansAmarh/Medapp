import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants.dart';

/// A staff member allowed to manage products: a document in `admin/{email}`.
class AdminProfile {
  const AdminProfile({
    required this.email,
    this.firstName = '',
    this.lastName = '',
  });

  final String email;
  final String firstName;
  final String lastName;

  String get displayName {
    final name = '$firstName $lastName'.trim();
    return name.isEmpty ? email : name;
  }

  String get initials {
    final parts = [firstName, lastName].where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return email.isEmpty ? '?' : email[0].toUpperCase();
    return parts.map((p) => p[0].toUpperCase()).join();
  }
}

enum AuthFailureCode {
  wrongCredentials,
  notAdmin,
  tooManyAttempts,
  network,
  disabled,
  invalidEmail,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure(this.code);
  final AuthFailureCode code;
}

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Stream<User?> get userChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// The admin record for [user], or null if they are not an admin.
  Future<AdminProfile?> loadAdminProfile(User user) async {
    final email = user.email;
    if (email == null || email.isEmpty) return null;
    final admins = _db.collection(kAdminCollection);
    var doc = await admins.doc(email).get();
    if (!doc.exists && email != email.toLowerCase()) {
      doc = await admins.doc(email.toLowerCase()).get();
    }
    if (!doc.exists) return null;
    final data = doc.data() ?? const <String, dynamic>{};
    return AdminProfile(
      email: email,
      firstName: data['firstname'] as String? ?? '',
      lastName: data['lastname'] as String? ?? '',
    );
  }

  /// Signs in and confirms the account is an admin. Non-admin accounts are
  /// signed straight back out.
  Future<AdminProfile> signIn(String email, String password) async {
    final UserCredential credential;
    try {
      credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapCode(e.code));
    }

    final user = credential.user;
    if (user == null) throw const AuthFailure(AuthFailureCode.unknown);

    AdminProfile? profile;
    try {
      profile = await loadAdminProfile(user);
    } on FirebaseException {
      await _auth.signOut();
      throw const AuthFailure(AuthFailureCode.network);
    }
    if (profile == null) {
      await _auth.signOut();
      throw const AuthFailure(AuthFailureCode.notAdmin);
    }
    return profile;
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      // Don't reveal whether an account exists for this email.
      if (e.code == 'user-not-found') return;
      throw AuthFailure(_mapCode(e.code));
    }
  }

  Future<void> signOut() => _auth.signOut();

  static AuthFailureCode _mapCode(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'INVALID_LOGIN_CREDENTIALS':
        return AuthFailureCode.wrongCredentials;
      case 'invalid-email':
        return AuthFailureCode.invalidEmail;
      case 'too-many-requests':
        return AuthFailureCode.tooManyAttempts;
      case 'network-request-failed':
        return AuthFailureCode.network;
      case 'user-disabled':
        return AuthFailureCode.disabled;
      default:
        return AuthFailureCode.unknown;
    }
  }
}
