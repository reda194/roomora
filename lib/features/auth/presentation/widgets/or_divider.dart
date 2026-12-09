import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Figma: "Or" — 62px line, 12 gap, label, 12 gap, 62px line.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key, this.label = 'Or continue with'});

  final String label;

  @override
  Widget build(BuildContext context) {
    final line = SvgPicture.asset(
      AppAssets.dividerLine,
      width: 62.w,
      height: 1,
      fit: BoxFit.fill,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        line,
        SizedBox(width: 12.w),
        Text(label, style: AppTextStyles.dividerLabel),
        SizedBox(width: 12.w),
        line,
      ],
    );
  }
}
