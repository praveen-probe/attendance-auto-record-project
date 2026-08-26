import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import '../../core/models/user.dart' as model;
import '../../core/services/firebase_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/audit_log_service.dart';
import '../../core/utils/auth_error_mapper.dart';

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});

/// Owns the full authentication + profile-resolution flow described in the
/// Day 2 spec:
///   Firebase Auth -> currentUser.uid -> Firestore users/{uid} -> role -> state
///
/// The resulting `role` on [AuthState] is what `role_router.dart` uses to
/// redirect automatically — this class never navigates directly, so there is
/// exactly one place (the router) that decides which dashboard is shown.
class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState.unknown()) {
    _initAuthListener();
  }

  final FirebaseService _firebaseService = FirebaseService();

  // Set while signInWithRole() is resolving the profile. The authStateChanges
  // listener below also fires on a fresh sign-in, and if it wins the race it
  // would call _loadProfileAndResolveState() WITHOUT the role context needed
  // to auto-create a missing Firestore profile — producing the misleading
  // "Your profile is not registered. Please contact your administrator."
  // error for users who exist only in Firebase Auth (e.g. created from the
  // Firebase console, or registered through this app before this fix).
  bool _isResolvingWithRole = false;

  void _initAuthListener() {
    auth.FirebaseAuth.instance.authStateChanges().listen((auth.User? user) {
      if (user == null) {
        state = const AuthState.unauthenticated();
        return;
      }

      // If signInWithRole() is mid-air, it will resolve the profile with the
      // selected role — skip the listener's role-less resolution entirely.
      if (_isResolvingWithRole) return;

      // Fires on a cold-start with a cached session, or on a sign-in that
      // wasn't initiated through signInWithRole(). For a cached session we
      // don't know which role the person intended (no login form was
      // submitted), so a missing profile here falls back to the "contact
      // your administrator" message rather than guessing a role to
      // auto-create with.
      _loadProfileAndResolveState(user.uid);
      // Best-effort FCM token sync — never let a notification failure
      // break the auth flow.
      try {
        NotificationService().syncTokenAfterLogin();
      } catch (_) {
        // Ignore — FCM token sync is non-critical.
      }
    });
  }

  /// Called from the login screen after the user picks a role and submits
  /// the form. Signs in, then resolves (or creates) their Firestore profile.
  Future<void> signInWithRole({
    required String email,
    required String password,
    required String selectedRole,
  }) async {
    state = const AuthState.authenticating();
    _isResolvingWithRole = true;

    try {
      final credential = await auth.FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        _isResolvingWithRole = false;
        state = const AuthState.error('Authentication failed. Please try again.');
        return;
      }

      try {
        await _loadProfileAndResolveState(
          firebaseUser.uid,
          fallbackEmail: firebaseUser.email ?? email.trim(),
          fallbackName: firebaseUser.displayName,
          roleToCreateIfMissing: selectedRole,
          selectedRole: selectedRole,
        );
      } finally {
        _isResolvingWithRole = false;
      }
    } on auth.FirebaseAuthException catch (e) {
      _isResolvingWithRole = false;
      state = AuthState.error(mapAuthErrorToMessage(e));
    } catch (_) {
      _isResolvingWithRole = false;
      state = const AuthState.error('Something went wrong. Please try again.');
    }
  }

  /// Reads users/{uid} from Firestore by UID only (never by email — see
  /// Day 2 Task 3). Handles every outcome without throwing:
  ///  - profile exists -> authenticated with that profile's role
  ///  - profile missing + [roleToCreateIfMissing] given -> auto-create it
  ///  - profile missing + no role to create with -> friendly "contact admin" error
  ///  - profile exists but its role doesn't match [selectedRole] -> friendly error
  Future<void> _loadProfileAndResolveState(
    String uid, {
    String? fallbackEmail,
    String? fallbackName,
    String? roleToCreateIfMissing,
    String? selectedRole,
  }) async {
    state = AuthState.loadingProfile(uid);

    model.User? profile;
    try {
      profile = await _firebaseService.getUser(uid);
    } catch (_) {
      // Corrupt/unreadable profile document — treat the same as "missing"
      // rather than propagating a raw Firestore/parsing error.
      profile = null;
    }

    if (profile == null) {
      if (roleToCreateIfMissing == null) {
        // Cold-start / cached session with no profile and no role context
        // to safely create one with.
        state = const AuthState.error(
          'Your profile is not registered. Please contact your administrator.',
        );
        return;
      }

      try {
        final newProfile = model.User(
          uid: uid,
          name: (fallbackName != null && fallbackName.trim().isNotEmpty)
              ? fallbackName.trim()
              : (fallbackEmail ?? uid).split('@').first,
          email: fallbackEmail ?? '',
          role: roleToCreateIfMissing,
          createdAt: DateTime.now(),
        );
        await _firebaseService.createUser(uid, newProfile);
        profile = newProfile;
      } catch (_) {
        state = const AuthState.error(
          'Your profile is not registered. Please contact your administrator.',
        );
        return;
      }
    }

    if (selectedRole != null && profile.role != selectedRole) {
      state = AuthState.error(
        'This account is registered as "${profile.role}". Please select that role to continue.',
      );
      return;
    }

    state = AuthState.authenticated(uid: uid, role: profile.role);

    // Phase 13: Audit log the successful login/registration.
    AuditLogService().log(
      action: 'login',
      actor: profile,
      targetType: 'user',
      targetId: uid,
      targetName: profile.name,
      details: 'User logged in as ${profile.role}',
    );
  }

  Future<void> signOut() async {
    await auth.FirebaseAuth.instance.signOut();
    state = const AuthState.unauthenticated();
  }

  /// Sends a password reset email to the given address.
  ///
  /// Works for all roles (student, teacher, admin) since Firebase Auth
  /// handles password resets at the account level, independent of role.
  /// Returns a user-friendly error message on failure, or null on success.
  Future<String?> sendPasswordResetEmail(String email) async {
    try {
      await auth.FirebaseAuth.instance.sendPasswordResetEmail(
        email: email.trim(),
      );
      return null;
    } on auth.FirebaseAuthException catch (e) {
      return mapAuthErrorToMessage(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }
}

enum AuthStatus { unknown, unauthenticated, authenticating, loadingProfile, authenticated, error }

class AuthState {
  final AuthStatus status;
  final String? uid;
  final String? role;
  final String? errorMessage;

  const AuthState._({required this.status, this.uid, this.role, this.errorMessage});

  const AuthState.unknown() : this._(status: AuthStatus.unknown);
  const AuthState.unauthenticated() : this._(status: AuthStatus.unauthenticated);
  const AuthState.authenticating() : this._(status: AuthStatus.authenticating);
  const AuthState.loadingProfile(String uid) : this._(status: AuthStatus.loadingProfile, uid: uid);
  const AuthState.authenticated({required String uid, required String role})
      : this._(status: AuthStatus.authenticated, uid: uid, role: role);
  const AuthState.error(String message) : this._(status: AuthStatus.error, errorMessage: message);

  bool get isLoading =>
      status == AuthStatus.unknown ||
      status == AuthStatus.authenticating ||
      status == AuthStatus.loadingProfile;
}
