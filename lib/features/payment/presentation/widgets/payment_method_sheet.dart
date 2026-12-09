import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/option_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../models/saved_payment_method.dart';

/// What the user did in the Payment Method sheet.
sealed class PaymentSheetResult {
  const PaymentSheetResult();
}

/// "Checkout" with [method] selected.
class PayWithSaved extends PaymentSheetResult {
  const PayWithSaved(this.method);
  final SavedPaymentMethod method;
}

/// "Add Payment Method" — enter a new card.
class AddNewPaymentMethod extends PaymentSheetResult {
  const AddNewPaymentMethod();
}

/// Shows the Payment Method sheet (Figma "Payemnt", 1:8821) over a dimmed,
/// lightly blurred backdrop (black @24%, CSS blur 2px). Resolves to the
/// chosen action, or `null` if dismissed.
Future<PaymentSheetResult?> showPaymentMethodSheet(
  BuildContext context, {
  List<SavedPaymentMethod> methods = SavedPaymentMethod.samples,
  String? selectedId,
}) {
  return showAppSheet<PaymentSheetResult>(
    context: context,
    barrierLabel: 'Close payment methods',
    blurSigma: 2,
    builder: (_) => PaymentMethodSheet(
      methods: methods,
      initialSelectedId: selectedId ?? SavedPaymentMethod.defaultSelectedId,
    ),
  );
}

/// Figma sheet: white, top radius 24, from y 488. Handle (60x6) at 504,
/// "Payment Method" 526, method cards (380x78) at 564 / 658, "Add Payment
/// Method" (380x56) at 752, Checkout button at 824.
class PaymentMethodSheet extends StatefulWidget {
  const PaymentMethodSheet({
    super.key,
    required this.methods,
    required this.initialSelectedId,
  });

  final List<SavedPaymentMethod> methods;
  final String initialSelectedId;

  @override
  State<PaymentMethodSheet> createState() => _PaymentMethodSheetState();
}

class _PaymentMethodSheetState extends State<PaymentMethodSheet> {
  late String _selectedId = widget.initialSelectedId;

  SavedPaymentMethod? get _selected {
    for (final m in widget.methods) {
      if (m.id == _selectedId) return m;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return OptionSheetBody(
      title: 'Payment Method',
      children: [
        for (final m in widget.methods) ...[
          OptionCard(
            leading: SvgPicture.asset(
              m.logo,
              width: m.logoWidth.w,
              height: m.logoHeight.w,
            ),
            title: m.title,
            detail: m.detail,
            selected: m.id == _selectedId,
            onTap: () => setState(() => _selectedId = m.id),
          ),
          SizedBox(height: 16.h),
        ],
        AddOptionRow(
          label: 'Add Payment Method',
          onTap: () => Navigator.of(context).pop(const AddNewPaymentMethod()),
        ),
        SizedBox(height: 16.h), // add row end 808 → button 824
        PrimaryButton(
          label: 'Checkout',
          onPressed: selected == null
              ? null
              : () => Navigator.of(context).pop(PayWithSaved(selected)),
        ),
      ],
    );
  }
}
