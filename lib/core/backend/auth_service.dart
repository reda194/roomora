import 'package:supabase_flutter/supabase_flutter.dart';

/// A user-facing auth failure.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.needsVerification = false});

  final String message;

  /// The account exists but its email is not confirmed yet.
  final bool needsVerification;

  @override
  String toString() => 'AuthFailure($message)';
}

/// Result of a sign-up: either signed in already (email confirmation
/// disabled on the project) or waiting for the emailed code.
enum SignUpOutcome { signedIn, codeSent }

/// Email + password authentication with Supabase Auth. The session lives
/// in secure storage (see `SecureSessionStorage`); the backend verifies its
/// access token.
class AuthService {
  AuthService(this._auth);

  final GoTrueClient _auth;

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static bool isValidEmail(String value) => _email.hasMatch(value.trim());

  User? get currentUser => _auth.currentUser;
  String? get accessToken => _auth.currentSession?.accessToken;
  Stream<AuthState> get changes => _auth.onAuthStateChange;

  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String fullName,
  }) => _guard(() async {
    final res = await _auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim()},
    );
    // With email confirmation on, an already-registered email returns a
    // user with no identities instead of an error (anti-enumeration).
    final identities = res.user?.identities;
    if (res.session == null && identities != null && identities.isEmpty) {
      throw const AuthFailure(
        'An account with this email already exists. Sign in instead.',
      );
    }
    return res.session != null
        ? SignUpOutcome.signedIn
        : SignUpOutcome.codeSent;
  });

  Future<void> verifySignUpCode(String email, String code) => _guard(
    () => _auth.verifyOTP(
      email: email.trim(),
      token: code.trim(),
      // `signup` is deprecated for verifyOTP; `email` verifies the code
      // from the confirmation email.
      type: OtpType.email,
    ),
  );

  Future<void> resendSignUpCode(String email) =>
      _guard(() => _auth.resend(type: OtpType.signup, email: email.trim()));

  Future<void> signIn(String email, String password) => _guard(
    () => _auth.signInWithPassword(email: email.trim(), password: password),
  );

  Future<void> sendPasswordResetCode(String email) =>
      _guard(() => _auth.resetPasswordForEmail(email.trim()));

  /// Verifies the recovery code; this signs the user in so the password
  /// can be changed with [setNewPassword].
  Future<void> verifyRecoveryCode(String email, String code) => _guard(
    () => _auth.verifyOTP(
      email: email.trim(),
      token: code.trim(),
      type: OtpType.recovery,
    ),
  );

  Future<void> setNewPassword(String password) =>
      _guard(() => _auth.updateUser(UserAttributes(password: password)));

  /// Changes the password of the signed-in user after re-checking the
  /// current one.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _guard(() async {
    final email = _auth.currentUser?.email;
    if (email == null) throw const AuthFailure('Sign in to continue.');
    try {
      await _auth.signInWithPassword(email: email, password: currentPassword);
    } on AuthException catch (e) {
      if (e.code == 'invalid_credentials') {
        throw const AuthFailure('Your current password is incorrect.');
      }
      rethrow;
    }
    await _auth.updateUser(UserAttributes(password: newPassword));
  });

  Future<void> signOut() => _guard(() => _auth.signOut());

  /// Ends the session on this device only. Used after the account was
  /// deleted on the server: the stored session is removed before any network
  /// call, so this succeeds offline and never reports an error.
  Future<void> signOutLocally() async {
    try {
      await _auth.signOut(scope: SignOutScope.local);
    } on Exception {
      // The local session is already gone; the server one died with the user.
    }
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw failureFor(e);
    } on Exception {
      throw const AuthFailure(
        'No connection. Check your internet and try again.',
      );
    }
  }

  /// Maps Supabase Auth error codes to messages safe to show.
  static AuthFailure failureFor(AuthException e) => switch (e.code) {
    'invalid_credentials' => const AuthFailure('Incorrect email or password.'),
    'email_not_confirmed' => const AuthFailure(
      'Verify your email to continue. We sent you a code.',
      needsVerification: true,
    ),
    'user_already_exists' || 'email_exists' => const AuthFailure(
      'An account with this email already exists. Sign in instead.',
    ),
    'otp_expired' => const AuthFailure(
      'This code is invalid or has expired. Request a new one.',
    ),
    'weak_password' => AuthFailure(
      e.message.isNotEmpty ? e.message : 'Choose a stronger password.',
    ),
    'same_password' => const AuthFailure(
      'Choose a password different from your current one.',
    ),
    'over_email_send_rate_limit' || 'over_request_rate_limit' =>
      const AuthFailure('Too many attempts. Wait a minute and try again.'),
    'signup_disabled' || 'email_provider_disabled' => const AuthFailure(
      'Sign-up is currently unavailable.',
    ),
    _ => const AuthFailure('Something went wrong. Try again.'),
  };
}
