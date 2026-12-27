import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/backend/api_client.dart';
import '../../../../core/backend/idempotency.dart';
import '../../../../core/backend/live_backend.dart';
import '../../../../core/backend/live_sync.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_message.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../../../cart/presentation/widgets/cart_item_card.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../address/presentation/cubit/address_book_cubit.dart';
import '../../../address/presentation/models/shipping_address.dart';
import '../../../order/presentation/order_placement.dart';
import '../../../payment/presentation/widgets/payment_method_sheet.dart';
import '../../../address/presentation/widgets/address_sheet.dart';
import '../models/checkout_order.dart';
import '../widgets/order_summary.dart';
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

  /// Sent with every attempt to place this exact order, so a retry after a
  /// lost response returns the same order instead of placing a second one.
  /// Cleared whenever the order changes (a different order needs a new key).
  String? _idempotencyKey;

  /// A live order is being placed: the button is disabled meanwhile.
  bool _placing = false;

  late final _note = TextEditingController(text: widget.order.note);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// Keeps the chosen address current when it is edited or deleted from
  /// the address book (e.g. "Edit or delete addresses" in the picker).
  void _syncAddress(List<ShippingAddress> saved) {
    if (_order.address.isNone) return;
    final match = saved.where((a) => a.id == _order.address.id);
    if (match.isNotEmpty) {
      if (match.first != _order.address) {
        _updateOrder(_order.withAddress(match.first));
      }
    } else if (!isDemoCheckout(context)) {
      _updateOrder(
        _order.withAddress(saved.isEmpty ? ShippingAddress.none : saved.first),
      );
    }
  }

  void _updateOrder(CheckoutOrder next) {
    setState(() {
      _order = next;
      _idempotencyKey = null;
    });
  }

  @override
  void initState() {
    super.initState();
    // Live builds use the user's own addresses, never the Figma sample.
    if (!isDemoCheckout(context)) {
      final saved = context.read<AddressBookCubit>().state;
      _order = _order.withAddress(
        saved.isEmpty ? ShippingAddress.none : saved.first,
      );
    }
  }

  void _setQuantity(String productId, int q) {
    _updateOrder(_order.withLineQuantity(productId, q));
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
      _updateOrder(_order.withAddress(address));
    }
  }

  Future<void> _selectVoucher() async {
    if (!isDemoCheckout(context)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Vouchers aren’t available yet.')),
        );
      return;
    }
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
    if (!isDemoCheckout(context)) {
      showAppMessage(context, 'Orders are paid in cash on delivery.');
      return;
    }
    final result = await showPaymentMethodSheet(context);
    if (!mounted || result == null) return;
    switch (result) {
      case PayWithSaved():
        final m = result.method;
        final placed = placeOrder(
          context,
          _order,
          paidWith: '${m.title} ${m.detail}',
        );
        // `go` replaces the checkout flow so back can't re-submit the order.
        context.go(AppRoutes.orderSuccess, extra: placed);
      case AddNewPaymentMethod():
        context.push(AppRoutes.payment, extra: _order);
    }
  }

  /// Demo: checkout needs a payment method, so it opens the same sheet.
  /// Live: places a cash-on-delivery order on the server.
  void _checkout() {
    if (isDemoCheckout(context)) {
      _selectPayment();
    } else {
      _placeLiveOrder();
    }
  }

  Future<void> _placeLiveOrder() async {
    if (_placing) return;
    final live = LiveBackend.maybeOf(context);
    if (live == null) return;
    if (!live.isSignedIn) {
      showAppMessage(context, 'Sign in to place your order.');
      context.push(AppRoutes.signIn);
      return;
    }
    if (_order.address.isNone) {
      showAppMessage(context, 'Add a delivery address to place your order.');
      await _editAddress();
      return;
    }
    final order = _order;
    final key = _idempotencyKey ??= newIdempotencyKey();
    setState(() => _placing = true);
    try {
      final placed = await placeLiveOrder(context, order, idempotencyKey: key);
      if (!mounted) return;
      // `go` replaces the checkout flow so back can't re-submit the order.
      context.go(AppRoutes.orderSuccess, extra: placed);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _placing = false);
      showAppMessage(context, checkoutErrorMessage(e, order));
      if (e.code == 'OUT_OF_STOCK' || e.code == 'PRODUCT_UNAVAILABLE') {
        // Show the current stock everywhere (product pages, cart).
        unawaited(context.read<LiveSync?>()?.reloadCatalog());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final scaffold = _buildScaffold(context, bottomInset);
    // The address book is app-scoped; isolated screen tests may omit it.
    final book = context.read<AddressBookCubit?>();
    if (book == null) return scaffold;
    return BlocListener<AddressBookCubit, List<ShippingAddress>>(
      bloc: book,
      listener: (context, saved) => _syncAddress(saved),
      child: scaffold,
    );
  }

  Widget _buildScaffold(BuildContext context, double bottomInset) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(title: 'Checkout', onBack: _back),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
                  child: Column(
                    children: [
                      GlassAppBar.slot,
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
                    // Unclipped so items slide up under the glass app bar.
                    clipBehavior: Clip.none,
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
                              note: isDemoCheckout(context) ? null : _note,
                              onNoteChanged: (v) =>
                                  _updateOrder(_order.withNote(v)),
                              paymentValue: isDemoCheckout(context)
                                  ? null
                                  : cashOnDeliveryLabel,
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
                            label: isDemoCheckout(context)
                                ? 'Checkout'
                                : _placing
                                ? 'Placing order…'
                                : 'Place Order',
                            onCheckout: _placing ? null : _checkout,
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
      ),
    );
  }
}

/// Sheet body. Gaps are Figma top-to-top distances from the sheet (y 284).
class _SheetContent extends StatelessWidget {
  const _SheetContent({
    required this.order,
    this.paymentValue,
    required this.onEditAddress,
    required this.onSelectPayment,
    required this.onSelectVoucher,
    this.note,
    this.onNoteChanged,
  });

  final CheckoutOrder order;

  /// Live orders: the customer's note field; `null` hides it (demo).
  final TextEditingController? note;
  final ValueChanged<String>? onNoteChanged;

  /// The fixed payment method (live: cash on delivery); `null` = choose.
  final String? paymentValue;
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
        _SelectField(
          hint: 'Select Payment method',
          value: paymentValue,
          onTap: onSelectPayment,
        ),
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
        if (note case final controller?) ...[
          SizedBox(height: 16.h),
          TopAlignedBox(
            minHeight: 38.h,
            child: Text(
              'Note for the store (optional)',
              style: AppTextStyles.fieldLabel,
            ),
          ),
          AppTextField(
            controller: controller,
            hintText: 'e.g. Please call before delivery',
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              LengthLimitingTextInputFormatter(CheckoutOrder.maxNoteLength),
            ],
            onChanged: onNoteChanged,
          ),
        ],
        // Field end 618; the pinned summary starts at 652 on the 926 frame.
        SizedBox(height: 16.h),
      ],
    );
  }
}

/// Pinned order summary + CTA (Figma y 652–880). Pinned so the totals and
/// CTA stay fully visible on shorter phones.
class _CheckoutFooter extends StatelessWidget {
  const _CheckoutFooter({
    required this.order,
    required this.label,
    required this.onCheckout,
  });

  final CheckoutOrder order;
  final String label;

  /// `null` disables the button (an order is being placed).
  final VoidCallback? onCheckout;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OrderSummary(order: order),
        PrimaryButton(label: label, onPressed: onCheckout),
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
