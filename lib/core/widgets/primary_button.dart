import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Figma: "Button Container" — black pill, 56 tall, radius 30.
/// Pass `onPressed: null` for the disabled (black @10%) state.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.width,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Defaults to filling the available width.
  final double? width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      height: 56.h,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          // Figma "Create Account" empty state: black @10%, white label.
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.onPrimary,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30.r),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          style: AppTextStyles.button,
        ),
      ),
    );
  }
}
