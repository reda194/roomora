import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/option_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../models/voucher.dart';

/// What the user did in the voucher sheet.
sealed class VoucherSheetResult {
  const VoucherSheetResult();
}

class ApplyVoucher extends VoucherSheetResult {
  const ApplyVoucher(this.voucher);
  final Voucher voucher;
}

class RemoveVoucher extends VoucherSheetResult {
  const RemoveVoucher();
}

/// Opens the voucher picker from Checkout's "Promo/voucher" field.
/// Resolves to the user's choice, or `null` if dismissed.
Future<VoucherSheetResult?> showVoucherSheet(
  BuildContext context, {
  required double subtotal,
  Voucher? applied,
}) {
  return showAppSheet<VoucherSheetResult>(
    context: context,
    barrierLabel: 'Close vouchers',
    blurSigma: 2,
    builder: (_) => VoucherSheet(subtotal: subtotal, applied: applied),
  );
}

/// Not in Figma: the Payment Method sheet's layout (1:8821) applied to
/// promo codes — a code field, the available vouchers (those whose minimum
/// spend isn't met are dimmed), "Apply Voucher", and "Remove voucher" when
/// one is applied.
class VoucherSheet extends StatefulWidget {
  const VoucherSheet({
    super.key,
    required this.subtotal,
    this.applied,
    this.vouchers = Voucher.available,
  });

  /// Item subtotal, for minimum-spend checks.
  final double subtotal;
  final Voucher? applied;
  final List<Voucher> vouchers;

  @override
  State<VoucherSheet> createState() => _VoucherSheetState();
}

class _VoucherSheetState extends State<VoucherSheet> {
  late Voucher? _selected = widget.applied;
  final _code = TextEditingController();
  String? _codeError;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _redeem(String input) {
    if (input.trim().isEmpty) return;
    final v = Voucher.byCode(input);
    setState(() {
      if (v == null) {
        _codeError = "That code isn't valid";
      } else if (!v.isEligible(widget.subtotal)) {
        _codeError = '${v.code} needs a ${v.condition.toLowerCase()}';
      } else {
        _codeError = null;
        _selected = v;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return OptionSheetBody(
      title: 'Promo/voucher',
      children: [
        AppTextField(
          controller: _code,
          hintText: 'Enter promo code',
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.characters,
          onSubmitted: _redeem,
        ),
        if (_codeError != null)
          Padding(
            padding: EdgeInsets.only(top: 8.h),
            child: Text(
              _codeError!,
              style: AppTextStyles.caption.copyWith(color: AppColors.error),
            ),
          ),
        SizedBox(height: 16.h),
        for (final v in widget.vouchers) ...[
          OptionCard(
            leading: Text(_badge(v), style: AppTextStyles.methodTitle),
            title: '${v.code} · ${v.title}',
            detail: v.condition,
            selected: v == selected,
            onTap: v.isEligible(widget.subtotal)
                ? () => setState(() {
                    _selected = v;
                    _codeError = null;
                  })
                : null,
          ),
          SizedBox(height: 16.h),
        ],
        PrimaryButton(
          label: 'Apply Voucher',
          onPressed: selected == null || selected == widget.applied
              ? null
              : () => Navigator.of(context).pop(ApplyVoucher(selected)),
        ),
        if (widget.applied != null) ...[
          SizedBox(height: 16.h),
          SecondaryButton(
            label: 'Remove voucher',
            onPressed: () => Navigator.of(context).pop(const RemoveVoucher()),
          ),
        ],
      ],
    );
  }

  /// Short tile text: "10%", "$50", or "Free" (no voucher icon in Figma).
  static String _badge(Voucher v) => switch (v.kind) {
    VoucherKind.percentOff => '${v.value.round()}%',
    VoucherKind.amountOff => '\$${v.value.round()}',
    VoucherKind.freeDelivery => 'Free',
  };
}
