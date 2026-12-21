import 'dart:convert';

/// Build-time configuration, passed with `--dart-define` (or
/// `--dart-define-from-file=config/<env>.json`, which is gitignored).
///
/// Only public values belong here: the Supabase project URL, its
/// publishable/anon key, and the Roomora API base URL. The service-role key
/// must never be given to the app.
class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabasePublishableKey,
    required this.apiBaseUrl,
    this.otpLength = defaultOtpLength,
    this.countryCode = defaultCountryCode,
  });

  /// Delivery country for new addresses until the app offers a picker
  /// (SAR catalog → Saudi Arabia). Product decision; override per build.
  static const String defaultCountryCode = 'SA';

  /// Supabase's default email OTP length; configurable per project.
  static const int defaultOtpLength = 6;

  static const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const _publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const _apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _countryCode = String.fromEnvironment(
    'DELIVERY_COUNTRY_CODE',
    defaultValue: defaultCountryCode,
  );
  static const _otpLength = int.fromEnvironment(
    'AUTH_OTP_LENGTH',
    defaultValue: defaultOtpLength,
  );

  final String supabaseUrl;
  final String supabasePublishableKey;

  /// e.g. `https://roomora-backend.onrender.com/v1` (includes the version).
  final String apiBaseUrl;

  /// Digits in the email verification / recovery code.
  final int otpLength;

  /// ISO 3166-1 alpha-2 country for new delivery addresses.
  final String countryCode;

  /// The values compiled into this build, or `null` when none were given
  /// (then the app runs on demo data — see `main.dart`).
  static AppConfig? fromEnvironment() {
    if (_supabaseUrl.isEmpty &&
        _publishableKey.isEmpty &&
        _apiBaseUrl.isEmpty) {
      return null;
    }
    final config = AppConfig(
      supabaseUrl: _supabaseUrl,
      supabasePublishableKey: _publishableKey,
      apiBaseUrl: _apiBaseUrl,
      otpLength: _otpLength,
      countryCode: _countryCode,
    );
    final problem = config.validate();
    if (problem != null) {
      throw StateError('Invalid app configuration: $problem');
    }
    return config;
  }

  /// Why this configuration is unusable, or `null` if it is fine. Never
  /// includes the key itself.
  String? validate() {
    final supabase = Uri.tryParse(supabaseUrl);
    if (supabase == null || !supabase.hasScheme || supabase.host.isEmpty) {
      return 'SUPABASE_URL must be an absolute URL';
    }
    final api = Uri.tryParse(apiBaseUrl);
    if (api == null || !api.hasScheme || api.host.isEmpty) {
      return 'API_BASE_URL must be an absolute URL';
    }
    if (supabasePublishableKey.isEmpty) {
      return 'SUPABASE_PUBLISHABLE_KEY is missing';
    }
    if (isSecretKey(supabasePublishableKey)) {
      return 'SUPABASE_PUBLISHABLE_KEY is a secret/service-role key; '
          'use the publishable (anon) key';
    }
    if (!RegExp(r'^[A-Z]{2}$').hasMatch(countryCode)) {
      return 'DELIVERY_COUNTRY_CODE must be two capital letters, e.g. SA';
    }
    if (otpLength < 6 || otpLength > 10) {
      return 'AUTH_OTP_LENGTH must be between 6 and 10';
    }
    return null;
  }

  /// True for keys that bypass row-level security: `sb_secret_…` keys and
  /// legacy JWT keys whose role claim is `service_role`.
  static bool isSecretKey(String key) {
    if (key.startsWith('sb_secret_')) return true;
    final parts = key.split('.');
    if (parts.length != 3) return false;
    try {
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final role = (jsonDecode(payload) as Map<String, dynamic>)['role'];
      return role == 'service_role';
    } on FormatException {
      return false;
    }
  }
}
