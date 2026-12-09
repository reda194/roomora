import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'app_sheet.dart';
import 'option_card.dart';
import 'primary_button.dart';
import 'secondary_button.dart';

/// Asks the user to confirm an action in the app's bottom-sheet style.
/// Resolves to `true` only when confirmed. [destructive] paints the
/// confirm button red (e.g. deleting the account).
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final confirmed = await showAppSheet<bool>(
    context: context,
    barrierLabel: 'Close',
    blurSigma: 2,
    builder: (sheetContext) => OptionSheetBody(
      title: title,
      children: [
        Text(message, style: AppTextStyles.bodySecondary),
        SizedBox(height: 32.h),
        if (destructive)
          SizedBox(
            height: 56.h,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.onPrimary,
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.of(sheetContext).pop(true),
              child: Text(confirmLabel, style: AppTextStyles.button),
            ),
          )
        else
          PrimaryButton(
            label: confirmLabel,
            onPressed: () => Navigator.of(sheetContext).pop(true),
          ),
        SizedBox(height: 16.h),
        SecondaryButton(
          label: cancelLabel,
          onPressed: () => Navigator.of(sheetContext).pop(false),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
