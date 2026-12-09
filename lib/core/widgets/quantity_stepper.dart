import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../constants/app_assets.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Figma: "Quantity Selector" (1:8748) — #F1F1F1 pill, 4 padding, 12 gap;
/// 24px white circles with 14px minus/plus icons around the value.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onDecrease,
    required this.onIncrease,
    this.readOnly = false,
  });

  final int value;

  /// Display-only (e.g. placed orders, Figma 1:10267): the pill looks the
  /// same as the live stepper, but the buttons are inert and hidden from
  /// accessibility, so only "Quantity n" is announced.
  final bool readOnly;

  /// `null` disables the button (e.g. at the minimum).
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Quantity $value',
      child: Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(50.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StepButton(
              icon: AppAssets.minus,
              label: 'Decrease quantity',
              onTap: onDecrease,
              readOnly: readOnly,
            ),
            SizedBox(width: 12.w),
            ExcludeSemantics(
              child: Text('$value', style: AppTextStyles.quantity),
            ),
            SizedBox(width: 12.w),
            _StepButton(
              icon: AppAssets.plus,
              label: 'Increase quantity',
              onTap: onIncrease,
              readOnly: readOnly,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.readOnly,
  });

  final String icon;
  final String label;
  final VoidCallback? onTap;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final face = SizedBox.square(
      dimension: 24.w,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SvgPicture.asset(AppAssets.qtyButtonBg, width: 24.w, height: 24.w),
          SvgPicture.asset(icon, width: 14.w, height: 14.w),
        ],
      ),
    );
    if (readOnly) return ExcludeSemantics(child: face);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(opacity: enabled ? 1 : 0.4, child: face),
      ),
    );
  }
}
