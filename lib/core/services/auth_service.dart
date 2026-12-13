import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';

/// Firebase email/password login for the whole app.
///
/// Firebase keeps the user signed in on the phone by itself, so the app only
/// asks for login again after [signOut].
class AuthService extends GetxService {
  FirebaseAuth? _auth;

  /// The signed-in user (null when logged out).
  final user = Rxn<User>();

  /// false if Firebase is not set up yet (no google-services.json etc.).
  bool ready = false;
  String? setupError;

  Future<AuthService> init() async {
    try {
      await Firebase.initializeApp();
      _auth = FirebaseAuth.instance;
      ready = true;
      try {
        // First event = the user restored from the phone (or null).
        user.value = await _auth!
            .authStateChanges()
            .first
            .timeout(const Duration(seconds: 5));
      } catch (_) {
        user.value = _auth!.currentUser;
      }
      _auth!.authStateChanges().listen((u) => user.value = u);
    } catch (e) {
      setupError = e.toString();
      debugPrint('Firebase is not set up: $e');
    }
    return this;
  }

  bool get isLoggedIn => ready && user.value != null;

  String get displayName {
    final u = user.value;
    if (u == null) return '';
    final n = u.displayName?.trim();
    if (n != null && n.isNotEmpty) return n;
    final e = u.email ?? '';
    return e.contains('@') ? e.split('@').first : e;
  }

  // ---------------- actions (return null = success, else a message) -------

  Future<String?> signIn(String email, String password) => _run(() async {
        await _auth!
            .signInWithEmailAndPassword(email: email, password: password);
      });

  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
  }) =>
      _run(() async {
        final cred = await _auth!
            .createUserWithEmailAndPassword(email: email, password: password);
        await cred.user?.updateDisplayName(name);
        await cred.user?.reload();
        user.value = _auth!.currentUser;
        user.refresh(); // same object, so tell listeners the name changed
      });

  Future<String?> sendReset(String email) =>
      _run(() => _auth!.sendPasswordResetEmail(email: email));

  Future<void> signOut() async {
    await _auth?.signOut();
    user.value = null;
  }

  /// Settings -> Log out button.
  Future<void> logoutWithConfirm() async {
    final ok = await Get.dialog<bool>(
          AlertDialog(
            title: const Text('Log out?'),
            content: const Text(
                'You will need to sign in again to use the app. Your scans stay on this phone.'),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Get.back(result: true),
                child: const Text('Log out'),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok) return;
    await signOut();
    Get.offAllNamed(AppRoutes.login);
  }

  // ---------------- helpers ----------------

  Future<String?> _run(Future<void> Function() job) async {
    if (!ready) {
      return 'Firebase is not set up yet. Run "flutterfire configure" and restart the app.';
    }
    try {
      await job();
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e.code);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  static String _message(String code) {
    switch (code) {
      case 'invalid-email':
        return 'That email address does not look right.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return 'Email or password is incorrect.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Try signing in.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a bit and try again.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      case 'operation-not-allowed':
        return 'Email sign-in is not enabled in Firebase yet.';
      default:
        return 'Something went wrong ($code). Please try again.';
    }
  }
}