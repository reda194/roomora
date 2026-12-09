import 'package:flutter/widgets.dart';

import '../theme/app_text_styles.dart';

/// Order-summary row (Checkout / Cart): label (Regular 16, 40%) on the
/// left, value (Medium 16) right-aligned.
class SummaryRow extends StatelessWidget {
  const SummaryRow({
    super.key,
    required this.label,
    required this.value,
    this.labelStyle,
  });

  final String label;
  final String value;

  /// Override, e.g. [AppTextStyles.summaryStrong] for "Order total".
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: labelStyle ?? AppTextStyles.summaryLabel),
        ),
        Text(value, style: AppTextStyles.summaryStrong),
      ],
    );
  }
}
