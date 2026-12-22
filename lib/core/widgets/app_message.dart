import 'package:flutter/material.dart';

/// A short floating confirmation or error (replaces any current one).
void showAppMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
}

/// For features with no backend yet (social login, account deletion…):
/// says so instead of pretending to work.
void showNotAvailableYet(BuildContext context, String feature) =>
    showAppMessage(context, '$feature isn’t available yet.');
