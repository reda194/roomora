import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the phone app. Swappable so tests don't need the platform plugin.
typedef PhoneLauncher = Future<bool> Function(Uri uri);

abstract final class CourierContact {
  // TODO: use the assigned courier's number from the orders API.
  static const String demoPhone = '+18025550147';
  static const String demoPhoneDisplay = '+1 802-555-0147';

  static PhoneLauncher launcher = launchUrl;

  /// Calls the courier; where calling isn't possible (e.g. a simulator or
  /// tablet), shows the number instead.
  static Future<void> call(
    BuildContext context, {
    String phone = demoPhone,
    String display = demoPhoneDisplay,
  }) async {
    var ok = false;
    try {
      ok = await launcher(Uri(scheme: 'tel', path: phone));
    } on Exception {
      ok = false;
    }
    if (ok || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            "Calling isn't available on this device. "
            'Courier: $display',
          ),
        ),
      );
  }
}
