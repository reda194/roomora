import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../constants/app_assets.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Figma: "Search"/"… Field Background" — white pill, 50 tall, radius 80,
/// 1px black@10% border, text inset 16. With [isPassword], shows the
/// Eye / Eye Closed toggle (20x20, 16 from the right edge).
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.isPassword = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
    this.onChanged,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String hintText;
  final bool isPassword;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscured = widget.isPassword;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50.h,
      padding: EdgeInsets.only(left: 16.w, right: widget.isPassword ? 0 : 16.w),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(80.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: widget.controller,
              obscureText: _obscured,
              // Figma renders hidden passwords as asterisks.
              obscuringCharacter: '*',
              enableSuggestions: !widget.isPassword,
              autocorrect: !widget.isPassword,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              autofillHints: widget.autofillHints,
              onSubmitted: widget.onSubmitted,
              onChanged: widget.onChanged,
              inputFormatters: widget.inputFormatters,
              textCapitalization: widget.textCapitalization,
              style: AppTextStyles.input,
              cursorColor: AppColors.primary,
              decoration: InputDecoration.collapsed(
                hintText: widget.hintText,
                hintStyle: AppTextStyles.inputHint,
              ),
            ),
          ),
          if (widget.isPassword) _visibilityToggle(),
        ],
      ),
    );
  }

  /// Padding widens the tap target to the full field height without moving
  /// the 20x20 icon off its Figma position (16 from the right edge).
  Widget _visibilityToggle() {
    return Semantics(
      button: true,
      label: _obscured ? 'Show password' : 'Hide password',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _obscured = !_obscured),
        child: Padding(
          padding: EdgeInsets.fromLTRB(12.w, 0, 16.w, 0),
          child: SvgPicture.asset(
            _obscured ? AppAssets.eyeClosed : AppAssets.eye,
            width: 20.w,
            height: 20.w,
          ),
        ),
      ),
    );
  }
}
