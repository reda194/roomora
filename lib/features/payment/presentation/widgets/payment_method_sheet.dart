import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_sheet.dart';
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
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final selected = _selected;
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, bottomInset + 12.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Bar: 60x6, black, radius 10.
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
              SizedBox(height: 16.h), // bar end 510 → title 526
              SizedBox(
                height: 38.h, // title 526 → first card 564
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    'Payment Method',
                    style: AppTextStyles.fieldLabel,
                  ),
                ),
              ),
              for (final m in widget.methods) ...[
                _MethodCard(
                  method: m,
                  selected: m.id == _selectedId,
                  onTap: () => setState(() => _selectedId = m.id),
                ),
                SizedBox(height: 16.h),
              ],
              _AddMethodRow(
                onTap: () =>
                    Navigator.of(context).pop(const AddNewPaymentMethod()),
              ),
              SizedBox(height: 16.h), // add row end 808 → button 824
              PrimaryButton(
                label: 'Checkout',
                onPressed: selected == null
                    ? null
                    : () => Navigator.of(context).pop(PayWithSaved(selected)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Figma "Payment Method" card shadow: 0 4 120, rgba(167,174,193,0.2).
const _cardShadow = [
  BoxShadow(color: Color(0x33A7AEC1), offset: Offset(0, 4), blurRadius: 120),
];

/// 380x78 white card, radius 15: 50px #F1F1F1 logo tile (radius 12) at
/// (16, 14), title/detail at x 78, checkbox at x 340.
class _MethodCard extends StatelessWidget {
  const _MethodCard({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final SavedPaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${method.title}, ${method.detail}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 78.h,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(15.r),
            boxShadow: _cardShadow,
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
                child: SvgPicture.asset(
                  method.logo,
                  width: method.logoWidth.w,
                  height: method.logoHeight.w,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(method.title, style: AppTextStyles.methodTitle),
                    SizedBox(height: 2.h),
                    Text(
                      method.detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.methodDetail,
                    ),
                  ],
                ),
              ),
              _Checkbox(checked: selected),
            ],
          ),
        ),
      ),
    );
  }
}

/// Figma "Checkbox": 20px in 2px padding. Unchecked: #ECE8E5 1.5px border,
/// radius 6, 80% opacity. Checked: the black tick asset.
class _Checkbox extends StatelessWidget {
  const _Checkbox({required this.checked});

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
/// add-circle icon, 14 gap, "Add Payment Method" (Medium 14 / 1.3).
class _AddMethodRow extends StatelessWidget {
  const _AddMethodRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add Payment Method',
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
            boxShadow: _cardShadow,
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
              Text('Add Payment Method', style: AppTextStyles.methodTitle),
            ],
          ),
        ),
      ),
    );
  }
}
