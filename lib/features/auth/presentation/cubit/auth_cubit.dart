import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Who is signed in, if anyone.
class AuthState extends Equatable {
  const AuthState({this.account});

  /// Email or phone of the signed-in user; `null` when signed out.
  final String? account;

  bool get isSignedIn => account != null;

  @override
  List<Object?> get props => [account];
}

/// Why a sign-in attempt was refused.
enum SignInError { invalidAccount, invalidPassword }

/// App-scoped session. In-memory and local for now — any well-formed
/// email/phone with a password of [minPasswordLength]+ characters signs in.
// TODO: call the auth API and keep the session token in secure storage
// (so the splash can restore it on the next launch).
class AuthCubit extends Cubit<AuthState> {
  AuthCubit([super.initial = const AuthState()]);

  static const int minPasswordLength = 8;

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  /// Email, or a phone number of 7–15 digits.
  static bool isValidAccount(String value) {
    final v = value.trim();
    if (_email.hasMatch(v)) return true;
    final digits = v.replaceAll(RegExp(r'[\s\-+().]'), '');
    return RegExp(r'^\d{7,15}$').hasMatch(digits);
  }

  static bool isValidPassword(String value) =>
      value.length >= minPasswordLength;

  /// Returns `null` on success, or why it failed.
  SignInError? signIn(String account, String password) {
    if (!isValidAccount(account)) return SignInError.invalidAccount;
    if (!isValidPassword(password)) return SignInError.invalidPassword;
    emit(AuthState(account: account.trim()));
    return null;
  }

  /// After sign-up verification (the code proved the account).
  void signedUp(String account) => emit(AuthState(account: account.trim()));

  void signOut() => emit(const AuthState());
}
