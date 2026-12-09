import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Figma: "Button" (Google / Facebook) — white pill, 56 tall, radius 30,
/// 1px black@10% border, 24px brand icon + 10 gap + label, centered.
class SocialButton extends StatelessWidget {
  const SocialButton({
    super.key,
    required this.iconAsset,
    required this.label,
    required this.onPressed,
  });

  final String iconAsset;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56.h,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.card,
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.border),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30.r),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(iconAsset, width: 24.w, height: 24.w),
            SizedBox(width: 10.w),
            Text(label, maxLines: 1, style: AppTextStyles.buttonSecondary),
          ],
        ),
      ),
    );
  }
}
