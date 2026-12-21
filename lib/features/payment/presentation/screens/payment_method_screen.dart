import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../checkout/presentation/models/checkout_order.dart';
import '../../../order/presentation/order_placement.dart';
import '../../../order/presentation/cubit/orders_cubit.dart';
import '../models/payment_card.dart';
import '../models/payment_gateway.dart';

/// Figma: Payment (1:8984, empty) and its filled state (1:9034) — 428x926.
///
/// Card form; "Checkout" is disabled (black @10%) until every field is
/// valid, then turns black — matching the two Figma states. Labels at
/// 135/239/343/447 with fields 38 below; the button is pinned 12 above the
/// home indicator (y 824).
class PaymentMethodScreen extends StatefulWidget {
  const PaymentMethodScreen({super.key, this.order, this.now});

  /// The order being paid for (from Checkout); `null` when opened directly.
  final CheckoutOrder? order;

  /// Clock override for expiry validation in tests.
  final DateTime? now;

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  final _number = TextEditingController();
  final _holder = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();

  late final Listenable _form = Listenable.merge([
    _number,
    _holder,
    _expiry,
    _cvv,
  ]);

  PaymentCard get _card => PaymentCard(
    number: _number.text,
    holderName: _holder.text,
    expiry: _expiry.text,
    cvv: _cvv.text,
  );

  @override
  void dispose() {
    _number.dispose();
    _holder.dispose();
    _expiry.dispose();
    _cvv.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  void _checkout() {
    // No payment provider is integrated in live builds; never simulate one.
    if (!isOrderingAvailable(context)) {
      showOrderingUnavailable(context);
      return;
    }
    if (!_card.isValid(now: widget.now)) return;
    FocusScope.of(context).unfocus();
    final order = widget.order;
    final declined = PaymentGateway.charge(_card, amount: order?.total ?? 0);
    if (declined != null) {
      // Nothing placed; the form stays filled in underneath to retry.
      context.push(AppRoutes.paymentFailed, extra: declined);
      return;
    }
    PlacedOrder? placed;
    if (order != null) {
      final digits = _number.text.replaceAll(RegExp(r'\D'), '');
      final last4 = digits.substring(digits.length - 4);
      placed = placeOrder(context, order, paidWith: 'Card **** $last4');
    }
    // `go` replaces the checkout flow so back can't re-submit the order.
    context.go(AppRoutes.orderSuccess, extra: placed ?? order);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(title: 'Payment Method', onBack: _back),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 24.h),
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GlassAppBar.slot,
                          SizedBox(height: 24.h), // header end 111 → 135
                          LabeledField(
                            label: 'Card Number',
                            field: AppTextField(
                              controller: _number,
                              hintText: 'Enter Card Number',
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [
                                AutofillHints.creditCardNumber,
                              ],
                              inputFormatters: const [
                                CardNumberInputFormatter(),
                              ],
                            ),
                          ),
                          SizedBox(height: 16.h), // field end 223 → 239
                          LabeledField(
                            label: 'Card Holder Name',
                            field: AppTextField(
                              controller: _holder,
                              // Figma: "Enter Holder Number" (copy slip).
                              hintText: 'Enter Holder Name',
                              keyboardType: TextInputType.name,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              autofillHints: const [
                                AutofillHints.creditCardName,
                              ],
                            ),
                          ),
                          SizedBox(height: 16.h),
                          LabeledField(
                            label: 'Expired',
                            field: AppTextField(
                              controller: _expiry,
                              hintText: 'MM/YY',
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [
                                AutofillHints.creditCardExpirationDate,
                              ],
                              inputFormatters: const [
                                ExpiryDateInputFormatter(),
                              ],
                            ),
                          ),
                          SizedBox(height: 16.h),
                          LabeledField(
                            label: 'CVV Code',
                            field: AppTextField(
                              controller: _cvv,
                              // Figma: "CCV" (copy slip).
                              hintText: 'CVV',
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [
                                AutofillHints.creditCardSecurityCode,
                              ],
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(4),
                              ],
                              onSubmitted: (_) => _checkout(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    24.w,
                    0,
                    24.w,
                    bottomInset + 12.h,
                  ),
                  child: ListenableBuilder(
                    listenable: _form,
                    builder: (context, _) => PrimaryButton(
                      label: 'Checkout',
                      onPressed: _card.isValid(now: widget.now)
                          ? _checkout
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
