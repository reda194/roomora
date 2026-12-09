import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../constants/app_assets.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Figma "Payment Method" card shadow: 0 4 120, rgba(167,174,193,0.2).
const optionCardShadow = [
  BoxShadow(color: Color(0x33A7AEC1), offset: Offset(0, 4), blurRadius: 120),
];

/// Selectable row from the Payment Method sheet (Figma 1:8821), reused by
/// the address and voucher pickers: 380x78 white card, radius 15; a 50px
/// #F1F1F1 tile (radius 12) holding [leading], title/detail, and a
/// checkbox on the right.
class OptionCard extends StatelessWidget {
  const OptionCard({
    super.key,
    required this.leading,
    required this.title,
    required this.detail,
    required this.selected,
    required this.onTap,
    this.semanticsLabel,
  });

  final Widget leading;
  final String title;
  final String detail;
  final bool selected;

  /// `null` disables the card (dimmed, not selectable).
  final VoidCallback? onTap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: semanticsLabel ?? '$title, $detail',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Container(
            height: 78.h,
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(15.r),
              boxShadow: optionCardShadow,
            ),
            child: Row(
              children: [
                Container(
                  width: 50.w,
                  height: 50.w,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: leading,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.methodTitle,
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.methodDetail,
                      ),
                    ],
                  ),
                ),
                AppCheckbox(checked: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma "Checkbox": 20px in 2px padding. Unchecked: #ECE8E5 1.5px border,
/// radius 6, 80% opacity. Checked: the black tick asset.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({super.key, required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(2.w),
      child: SizedBox.square(
        dimension: 20.w,
        child: checked
            ? SvgPicture.asset(
                AppAssets.checkboxChecked,
                width: 20.w,
                height: 20.w,
              )
            : Opacity(
                opacity: 0.8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.background, width: 1.5),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                ),
              ),
      ),
    );
  }
}

/// 380x56 white row, radius 15: 32px #F1F1F1 circle with a 24px
/// add-circle icon, 14 gap, [label] (Medium 14 / 1.3) — Figma "Add
/// Payment Method", reused for "Add New Address".
class AddOptionRow extends StatelessWidget {
  const AddOptionRow({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 56.h,
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(15.r),
            boxShadow: optionCardShadow,
          ),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 32.w,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SvgPicture.asset(
                      AppAssets.addCircleBg,
                      width: 32.w,
                      height: 32.w,
                    ),
                    SvgPicture.asset(
                      AppAssets.addCircle,
                      width: 24.w,
                      height: 24.w,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 14.w),
              Text(label, style: AppTextStyles.methodTitle),
            ],
          ),
        ),
      ),
    );
  }
}

/// Body of a bottom sheet in the Payment Method style: white, top radius
/// 24, 60x6 grab bar, a Medium 16 title 16 below it, then [children]
/// (each spaced by the caller). Scrolls if taller than the screen.
class OptionSheetBody extends StatelessWidget {
  const OptionSheetBody({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            24.w,
            16.h,
            24.w,
            bottomInset + 12.h + keyboard,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 60.w,
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              SizedBox(height: 16.h), // bar end → title
              SizedBox(
                height: 38.h, // title → first card
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Text(title, style: AppTextStyles.fieldLabel),
                ),
              ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}
