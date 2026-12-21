import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The signed-in user's editable details.
class UserProfile extends Equatable {
  const UserProfile({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
  });

  /// Figma placeholder user (Profile 1:9518, Personal Info filled 1:9759).
  static const placeholder = UserProfile(
    firstName: 'Arlene',
    lastName: 'McCoy',
    email: 'arlenemc24@gmail.com',
    phone: '802-508-7676',
  );

  /// Signed out / not loaded yet (live builds never show the placeholder).
  static const empty = UserProfile(
    firstName: '',
    lastName: '',
    email: '',
    phone: '',
  );

  final String firstName;
  final String lastName;
  final String email;
  final String phone;

  String get fullName => '$firstName $lastName'.trim();

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static bool isValidEmail(String value) =>
      _emailPattern.hasMatch(value.trim());

  /// 7–15 digits, ignoring spaces, dashes, dots, brackets and a leading +.
  static bool isValidPhone(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return RegExp(r'^\+?[\d\s\-().]+$').hasMatch(value.trim()) &&
        digits.length >= 7 &&
        digits.length <= 15;
  }

  bool get isValid =>
      firstName.trim().isNotEmpty &&
      lastName.trim().isNotEmpty &&
      isValidEmail(email) &&
      isValidPhone(phone);

  @override
  List<Object?> get props => [firstName, lastName, email, phone];
}

/// App-scoped user profile. In-memory until accounts are backed by an API.
class UserProfileCubit extends Cubit<UserProfile> {
  UserProfileCubit([super.initial = UserProfile.placeholder]);

  /// Saves trimmed values; ignores invalid input.
  void update(UserProfile profile) {
    final trimmed = UserProfile(
      firstName: profile.firstName.trim(),
      lastName: profile.lastName.trim(),
      email: profile.email.trim(),
      phone: profile.phone.trim(),
    );
    if (trimmed.isValid) emit(trimmed);
  }
}
