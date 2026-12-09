import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Figma: "Input Code" — [length] boxes of 60x70, radius 15, 12 apart.
///
/// A single hidden [TextField] owns the value (so paste, backspace and iOS
/// "From Messages" one-time-code autofill work); the boxes only render it.
/// While focused, the box holding the last typed digit (or the first box
/// when empty) gets a black border and a cursor, as in the Figma Typing state.
class OtpInput extends StatelessWidget {
  const OtpInput({
    super.key,
    required this.controller,
    required this.focusNode,
    this.length = 5,
    this.onCompleted,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;
  final ValueChanged<String>? onCompleted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: focusNode.requestFocus,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Invisible input that receives keystrokes / autofill.
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                autofocus: autofocus,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(length),
                ],
                showCursor: false,
                enableInteractiveSelection: false,
                decoration: const InputDecoration.collapsed(hintText: null),
                onChanged: (value) {
                  if (value.length == length) onCompleted?.call(value);
                },
              ),
            ),
          ),
          ListenableBuilder(
            listenable: Listenable.merge([controller, focusNode]),
            builder: (context, _) => _boxes(),
          ),
        ],
      ),
    );
  }

  Widget _boxes() {
    final code = controller.text;
    final isComplete = code.length == length;
    final activeIndex = focusNode.hasFocus && !isComplete
        ? (code.isEmpty ? 0 : code.length - 1)
        : null;

    return Semantics(
      label: 'Verification code, ${code.length} of $length digits entered',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < length; i++) ...[
              if (i > 0) SizedBox(width: 12.w),
              _CodeBox(
                digit: i < code.length ? code[i] : '',
                isActive: i == activeIndex,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One "Code Container": white, 1px border (black@10%, or black when active).
class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.digit, required this.isActive});

  final String digit;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60.w,
      height: 70.h,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(
          color: isActive ? AppColors.primary : AppColors.border,
        ),
        borderRadius: BorderRadius.circular(15.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (digit.isNotEmpty) Text(digit, style: AppTextStyles.otpDigit),
          // Figma "Line 8": 20px cursor, 4px after the digit.
          if (isActive) ...[
            if (digit.isNotEmpty) SizedBox(width: 4.w),
            Container(width: 1.4, height: 20.h, color: AppColors.primary),
          ],
        ],
      ),
    );
  }
}
