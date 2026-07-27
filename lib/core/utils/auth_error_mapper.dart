import 'package:firebase_auth/firebase_auth.dart';

/// Maps raw FirebaseAuthException codes to short, user-friendly messages.
///
/// Kept as a standalone function (not tied to any widget or notifier) so it
/// stays reusable anywhere auth errors need to be shown — currently only
/// AuthNotifier, but signup/password-reset flows can reuse this later
/// without duplicating the switch statement.
String mapAuthErrorToMessage(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact your administrator.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-credential':
        // Newer Firebase Auth versions return this generic code for both
        // wrong-password and user-not-found, to avoid leaking which one it was.
        return 'Incorrect email or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network and try again.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled. Please contact your administrator.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }
  return 'Something went wrong. Please try again.';
}
