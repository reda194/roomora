import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/summary_row.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../../../cart/presentation/widgets/cart_item_card.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../order/presentation/order_placement.dart';
import '../../../payment/presentation/widgets/payment_method_sheet.dart';
import '../../../address/presentation/widgets/address_sheet.dart';
import '../models/checkout_order.dart';
import '../widgets/voucher_sheet.dart';

/// The voucher field's text: "WELCOME10 · 10% off your order", or a note
/// when the cart no longer meets its minimum spend.
String? _voucherText(CheckoutOrder order) {
  final v = order.voucher;
  if (v == null) return null;
  return order.discount > 0
      ? '${v.code} · ${v.title}'
      : '${v.code} · ${v.condition} not met';
}

/// Figma: Checkout (1:8723) — frame 428x926.
///
/// Header and the item card on the background; a white sheet (top radius
/// 24, from y 284) holds address, payment, voucher and the order summary,
/// with the Checkout button pinned 12 above the home indicator.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.order});

  /// One product ("Buy now") or the whole cart ([CheckoutOrder.fromCart]).
  final CheckoutOrder order;

  /// Figma sample address (the default address).
  static String get sampleAddress => CheckoutOrder.defaultAddress.full;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  late CheckoutOrder _order = widget.order;

  void _setQuantity(String productId, int q) {
    setState(() => _order = _order.withLineQuantity(productId, q));
    // Keep the cart in step when checking out the cart.
    if (_order.fromCart) {
      context.read<CartCubit>().setQuantity(productId, q);
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _editAddress() async {
    final address = await showAddressSheet(
      context,
      selectedId: _order.address.id,
    );
    if (address != null && mounted) {
      setState(() => _order = _order.withAddress(address));
    }
  }

  Future<void> _selectVoucher() async {
    final result = await showVoucherSheet(
      context,
      subtotal: _order.subtotal,
      applied: _order.voucher,
    );
    if (result == null || !mounted) return;
    setState(() {
      _order = switch (result) {
        ApplyVoucher(:final voucher) => _order.withVoucher(voucher),
        RemoveVoucher() => _order.withVoucher(null),
      };
    });
  }

  /// Opens the Payment Method sheet (Figma 1:8821): pay with a saved method
  /// → Order Successful; "Add Payment Method" → the card form (1:8984).
  Future<void> _selectPayment() async {
    final result = await showPaymentMethodSheet(context);
    if (!mounted || result == null) return;
    switch (result) {
      case PayWithSaved():
        final m = result.method;
        placeOrder(context, _order, paidWith: '${m.title} ${m.detail}');
        // `go` replaces the checkout flow so back can't re-submit the order.
        context.go(AppRoutes.orderSuccess, extra: _order);
      case AddNewPaymentMethod():
        context.push(AppRoutes.payment, extra: _order);
    }
  }

  /// Checkout needs a payment method, so it opens the same sheet.
  void _checkout() => _selectPayment();

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
                child: Column(
                  children: [
                    _header(),
                    SizedBox(height: 24.h), // header end 111 → card 135
                  ],
                ),
              ),
              // Figma shows one item; a cart order lists every line, capped
              // at ~2 cards tall (the rest scroll) so the sheet stays usable.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: CartItemCard.height * 2 + 16.h,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.symmetric(horizontal: 24.w),
                  itemCount: _order.lines.length,
                  separatorBuilder: (_, __) => SizedBox(height: 16.h),
                  itemBuilder: (context, i) {
                    final line = _order.lines[i];
                    final id = line.product.id;
                    return CartItemCard(
                      product: line.product,
                      quantity: line.quantity,
                      onDecrease: line.canDecrease
                          ? () => _setQuantity(id, line.quantity - 1)
                          : null,
                      onIncrease: line.canIncrease
                          ? () => _setQuantity(id, line.quantity + 1)
                          : null,
                    );
                  },
                ),
              ),
              SizedBox(height: 34.h), // card end 250 → sheet 284
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24.r),
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
                          child: _SheetContent(
                            order: _order,
                            onEditAddress: _editAddress,
                            onSelectPayment: _selectPayment,
                            onSelectVoucher: _selectVoucher,
                          ),
                        ),
                      ),
                      // Sticky footer: the order total and the CTA stay fully
                      // visible on screens shorter than the 926pt frame.
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          24.w,
                          0,
                          24.w,
                          bottomInset + 12.h,
                        ),
                        child: _CheckoutFooter(
                          order: _order,
                          onCheckout: _checkout,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return SizedBox(
      height: 48.w,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: AppBackButton(onPressed: _back),
          ),
          Text('Checkout', style: AppTextStyles.appBarTitle),
        ],
      ),
    );
  }
}

/// Sheet body. Gaps are Figma top-to-top distances from the sheet (y 284).
class _SheetContent extends StatelessWidget {
  const _SheetContent({
    required this.order,
    required this.onEditAddress,
    required this.onSelectPayment,
    required this.onSelectVoucher,
  });

  final CheckoutOrder order;
  final VoidCallback onEditAddress;
  final VoidCallback onSelectPayment;
  final VoidCallback onSelectVoucher;

  @override
  Widget build(BuildContext context) {
    final faintDivider = SvgPicture.asset(
      AppAssets.dividerFaint,
      width: double.infinity,
      height: 1,
      fit: BoxFit.fill,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Address 300 → divider 338.
        TopAlignedBox(
          minHeight: 38.h,
          child: Semantics(
            button: true,
            label: 'Address',
            hint: 'Change delivery address',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onEditAddress,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text('Address', style: AppTextStyles.fieldLabel),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 1.h),
                    // Figma rotates the down-chevron -90° to point right.
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: SvgPicture.asset(
                        AppAssets.chevronDown,
                        width: 20.w,
                        height: 20.w,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        faintDivider,
        SizedBox(height: 15.h), // divider 338 → address 354
        TopAlignedBox(
          minHeight: 56.h, // address 354 → divider 410
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 2.h),
                child: SvgPicture.asset(
                  AppAssets.locationPin,
                  width: 16.w,
                  height: 16.w,
                ),
              ),
              SizedBox(width: 4.w),
              SizedBox(
                width: 264.w,
                child: Text(order.address.full, style: AppTextStyles.bodySmall),
              ),
            ],
          ),
        ),
        faintDivider,
        SizedBox(height: 15.h), // divider 410 → "Payment method" 426
        TopAlignedBox(
          minHeight: 38.h,
          child: Text('Payment method', style: AppTextStyles.fieldLabel),
        ),
        _SelectField(hint: 'Select Payment method', onTap: onSelectPayment),
        SizedBox(height: 16.h), // field end 514 → "Promo/voucher" 530
        TopAlignedBox(
          minHeight: 38.h,
          child: Text('Promo/voucher', style: AppTextStyles.fieldLabel),
        ),
        _SelectField(
          hint: 'Select voucher',
          value: _voucherText(order),
          onTap: onSelectVoucher,
        ),
        // Field end 618; the pinned summary starts at 652 on the 926 frame.
        SizedBox(height: 16.h),
      ],
    );
  }
}

/// Pinned order summary + CTA (Figma y 652–880): "SubTotal", dashed line,
/// item and delivery rows, dashed line, "Order total", Checkout button.
/// Pinned so the totals and CTA stay fully visible on shorter phones.
class _CheckoutFooter extends StatelessWidget {
  const _CheckoutFooter({required this.order, required this.onCheckout});

  final CheckoutOrder order;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final dashed = SvgPicture.asset(
      AppAssets.dividerDashed,
      width: double.infinity,
      height: 1,
      fit: BoxFit.fill,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TopAlignedBox(
          minHeight: 35.h, // "SubTotal" 652 → dashed 687
          child: Text('SubTotal', style: AppTextStyles.summaryStrong),
        ),
        dashed,
        SizedBox(height: 15.h), // dashed 687 → item 703
        TopAlignedBox(
          minHeight: 35.h, // item 703 → delivery 738
          child: SummaryRow(
            label: order.lines.length == 1
                ? 'Item (${order.itemCount}x):'
                : 'Items (${order.itemCount}x):',
            value: formatUsd(order.subtotal),
          ),
        ),
        TopAlignedBox(
          minHeight: 35.h, // delivery 738 → dashed 773
          child: SummaryRow(
            label: 'Delivery:',
            value: order.deliveryFee == 0
                ? 'FREE'
                : formatUsd(order.deliveryFee),
          ),
        ),
        // Not in Figma: shown only while a voucher takes something off.
        if (order.discount > 0)
          TopAlignedBox(
            minHeight: 35.h,
            child: SummaryRow(
              label: 'Discount (${order.voucher!.code}):',
              value: '-${formatUsd(order.discount)}',
            ),
          ),
        dashed,
        SizedBox(height: 15.h), // dashed 773 → total 789
        TopAlignedBox(
          minHeight: 35.h, // total 789 → button 824
          child: SummaryRow(
            label: 'Order total',
            value: formatUsd(order.total),
            labelStyle: AppTextStyles.summaryStrong,
          ),
        ),
        PrimaryButton(label: 'Checkout', onPressed: onCheckout),
      ],
    );
  }
}

/// Figma "Search"-style select field (1:8805): white pill, 50 tall,
/// hint (Regular 14 / 1.4, 40%) at 16, 20px chevron 16 from the right.
class _SelectField extends StatelessWidget {
  const _SelectField({required this.hint, required this.onTap, this.value});

  final String hint;

  /// The current choice; shown instead of [hint] (in black) when set.
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: hint,
      value: value,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 50.h,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          decoration: BoxDecoration(
            color: AppColors.card,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(80.r),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value ?? hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: value == null
                      ? AppTextStyles.inputHint
                      : AppTextStyles.input,
                ),
              ),
              SvgPicture.asset(
                AppAssets.dropdownArrow,
                width: 20.w,
                height: 20.w,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
