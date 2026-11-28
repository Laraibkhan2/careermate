import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// All Firebase Authentication calls live here, so controllers stay clean.
class AuthService {
  AuthService._();

  static User? get currentUser => FirebaseAuth.instance.currentUser;

  /// Web client id ("client_type": 3) from android/app/google-services.json.
  /// Google returns an id token for this client, which Firebase accepts.
  static const _webClientId =
      '849162234001-k9de2sal0us0hkgo6jorj9lhen40vk1m.apps.googleusercontent.com';

  static bool _googleReady = false;

  static Future<void> _initGoogle() async {
    if (_googleReady) return;
    await GoogleSignIn.instance.initialize(serverClientId: _webClientId);
    _googleReady = true;
  }

  /// True when the user can sign in with email + password (not Google only).
  static bool get hasPassword =>
      currentUser?.providerData.any((p) => p.providerId == 'password') ?? false;

  /// Shows the Google account picker and signs the user in to Firebase.
  /// Returns false if the user closed the picker without choosing an account.
  static Future<bool> signInWithGoogle() async {
    if (kIsWeb) {
      await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
      return true;
    }
    try {
      await _initGoogle();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw FirebaseAuthException(
          code: 'google-no-token',
          message: 'Google did not return a sign-in token. Please try again.',
        );
      }
      await FirebaseAuth.instance.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      throw FirebaseAuthException(
        code: 'google-sign-in-failed',
        message: 'Google sign-in failed (${e.code.name}). '
            'If this keeps happening, add the SHA-1 key of the app in '
            'Firebase > Project settings and download google-services.json again.'
            '${e.description == null ? '' : '\n${e.description}'}',
      );
    }
  }

  /// Changes the password of an email account.
  static Future<void> updatePassword(String password) async {
    await currentUser?.updatePassword(password);
  }

  static Future<User> signInWithEmail(String email, String password) async {
    final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return credential.user!;
  }

  /// Creates the account and stores [name] as the display name.
  static Future<User> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email.trim(), password: password);
    await credential.user!.updateDisplayName(name.trim());
    await credential.user!.reload();
    return FirebaseAuth.instance.currentUser!;
  }

  static Future<void> sendPasswordReset(String email) {
    return FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
  }

  static Future<void> updateName(String name) async {
    await currentUser?.updateDisplayName(name);
  }

  static Future<void> signOut() async {
    if (_googleReady) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await FirebaseAuth.instance.signOut();
  }

  /// Turns any error into a short message the user can understand.
  static String errorMessage(Object error) {
    if (error is! FirebaseAuthException) return '$error';
    return switch (error.code) {
      'invalid-email' => 'That email address is not valid.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'Email or password is wrong.',
      'email-already-in-use' => 'An account with this email already exists.',
      'weak-password' => 'Choose a stronger password (8+ characters).',
      'network-request-failed' => 'No internet connection.',
      'too-many-requests' => 'Too many attempts. Try again later.',
      'requires-recent-login' =>
        'For safety, log out and sign in again, then change your password.',
      'account-exists-with-different-credential' =>
        'This email already has an account. Sign in with email and password.',
      'operation-not-allowed' =>
        'Email sign-in is not enabled in the Firebase console.',
      _ => error.message ?? error.code,
    };
  }
}
