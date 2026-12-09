import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_text_styles.dart';
import 'top_aligned_box.dart';

/// Field label (Medium 16 / 1.4) with the input starting 38 below the
/// label's top, as in the Figma forms (e.g. label 153 → field 191).
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.field});

  final String label;
  final Widget field;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TopAlignedBox(
          minHeight: 38.h,
          child: Text(label, style: AppTextStyles.fieldLabel),
        ),
        field,
      ],
    );
  }
}
