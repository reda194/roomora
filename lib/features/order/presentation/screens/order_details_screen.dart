import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/backend/api_client.dart';
import '../../../../core/backend/live_backend.dart';
import '../../../../core/backend/live_sync.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/widgets/app_message.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_time_format.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../cart/presentation/widgets/cart_item_card.dart';
import '../../../checkout/presentation/widgets/order_summary.dart';
import '../../../address/presentation/models/shipping_address.dart';
import '../cubit/orders_cubit.dart';

/// Order details / receipt — not in Figma; composed from the Checkout
/// layout (1:8723): header, the order's item cards, then a white sheet
/// (top radius 24) with status, address, payment and voucher sections and
/// the same order summary. In progress: "Track Order". Delivered: "Buy
/// Again" (adds everything to the cart) and "View Tracking".
///
/// Server orders show the backend's status and payment status, the note
/// left at checkout, and "Cancel Order" while the backend allows it
/// (`placed` / `confirmed`). Courier tracking needs courier data the
/// backend does not have yet, so it is not offered for them.
class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({super.key, required this.order});

  final PlacedOrder order;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  /// A server cancellation is in flight: the button is disabled meanwhile.
  bool _cancelling = false;

  Future<void> _cancelServerOrder(PlacedOrder placed) async {
    final live = LiveBackend.maybeOf(context);
    if (live == null || _cancelling) return;
    final ok = await showConfirmSheet(
      context,
      title: 'Cancel this order?',
      message:
          "The store hasn't started preparing it yet, so you can still "
          'cancel. Nothing is charged for cash-on-delivery orders.',
      confirmLabel: 'Cancel Order',
      cancelLabel: 'Keep Order',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final orders = context.read<OrdersCubit>();
    final sync = context.read<LiveSync?>();
    setState(() => _cancelling = true);
    try {
      final updated = await live.userData.cancelOrder(placed.id);
      orders.updateServerOrder(updated);
      // The cancelled items are back in stock.
      unawaited(sync?.reloadCatalog());
      if (mounted) showAppMessage(context, 'Order cancelled.');
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppMessage(
        context,
        e.code == 'ORDER_NOT_CANCELLABLE'
            ? 'The store has already started preparing this order, so it '
                  "can't be cancelled in the app. Contact the store."
            : 'Could not cancel the order. Check your connection and try '
                  'again.',
      );
      if (e.code == 'ORDER_NOT_CANCELLABLE') {
        unawaited(sync?.refreshOrders());
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final orders = context.watch<OrdersCubit>();
    final placed = orders.byId(order.id) ?? order;
    final now = orders.clock();
    final stage = placed.stageAt(now);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    void back() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.orderHistory);
      }
    }

    void track() => context.push(AppRoutes.trackOrder, extra: placed);

    Future<void> cancel() async {
      final refundTo = placed.paidWith.isEmpty
          ? 'your payment method'
          : placed.paidWith;
      final ok = await showConfirmSheet(
        context,
        title: 'Cancel this order?',
        message:
            "It hasn't left the shop yet, so you can still cancel. You'll "
            'be refunded to $refundTo.',
        confirmLabel: 'Cancel Order',
        cancelLabel: 'Keep Order',
        destructive: true,
      );
      if (!ok || !context.mounted) return;
      final cancelled = orders.cancel(placed.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cancelled
                ? 'Order cancelled. Your refund is on its way.'
                : 'This order has already left the shop.',
          ),
        ),
      );
    }

    void buyAgain() {
      final cart = context.read<CartCubit>();
      for (final line in placed.order.lines) {
        cart.add(line.product, quantity: line.quantity);
      }
      context.push(AppRoutes.cart);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(title: 'Order Details', onBack: back),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 24.h),
                  child: GlassAppBar.slot,
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: CartItemCard.height * 2 + 16.h,
                  ),
                  child: ListView.separated(
                    // Unclipped so items slide up under the glass app bar.
                    clipBehavior: Clip.none,
                    shrinkWrap: true,
                    padding: EdgeInsets.symmetric(horizontal: 24.w),
                    itemCount: placed.order.lines.length,
                    separatorBuilder: (_, __) => SizedBox(height: 16.h),
                    itemBuilder: (context, i) {
                      final line = placed.order.lines[i];
                      return CartItemCard(
                        product: line.product,
                        quantity: line.quantity,
                        onDecrease: null,
                        onIncrease: null,
                        readOnly: true,
                        onTap: () => context.push(
                          AppRoutes.productDetails,
                          extra: line.product,
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(height: 34.h),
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
                            padding: EdgeInsets.fromLTRB(
                              24.w,
                              16.h,
                              24.w,
                              16.h,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _Section(
                                  title: 'Status',
                                  body: _statusText(placed, now),
                                ),
                                _Section(
                                  title: 'Order',
                                  body:
                                      '#${placed.id} · Placed '
                                      '${formatDate(placed.placedAt)}, '
                                      '${formatClock(placed.placedAt)}',
                                ),
                                _Section(
                                  title: 'Address',
                                  icon: AppAssets.locationPin,
                                  body: _addressText(placed.order.address),
                                ),
                                _Section(
                                  title: 'Payment method',
                                  body: switch (placed.server) {
                                    final s? =>
                                      '${placed.paidWith.isEmpty ? 'Cash on delivery' : placed.paidWith}'
                                          ' · ${s.paymentStatusLabel}',
                                    null =>
                                      placed.paidWith.isEmpty
                                          ? 'Paid'
                                          : placed.paidWith,
                                  },
                                ),
                                if (placed.server?.customerNote case final note?
                                    when note.isNotEmpty)
                                  _Section(title: 'Your note', body: note),
                                if (placed.order.voucher case final v?)
                                  _Section(
                                    title: 'Promo/voucher',
                                    body: '${v.code} · ${v.title}',
                                  ),
                                OrderSummary(
                                  order: placed.order,
                                  server: placed.server,
                                ),
                              ],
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
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: placed.isServerOrder
                                ? [
                                    if (placed.canCancelAt(now))
                                      SecondaryButton(
                                        label: _cancelling
                                            ? 'Cancelling…'
                                            : 'Cancel Order',
                                        onPressed: _cancelling
                                            ? null
                                            : () => _cancelServerOrder(placed),
                                      )
                                    else if (stage == OrderStage.cancelled ||
                                        stage == OrderStage.delivered)
                                      PrimaryButton(
                                        label: 'Buy Again',
                                        onPressed: buyAgain,
                                      )
                                    else
                                      Text(
                                        'Your order is being prepared. '
                                        'Contact the store for changes.',
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.bodySecondary,
                                      ),
                                  ]
                                : switch (stage) {
                                    OrderStage.delivered => [
                                      PrimaryButton(
                                        label: 'Buy Again',
                                        onPressed: buyAgain,
                                      ),
                                      SizedBox(height: 16.h),
                                      SecondaryButton(
                                        label: 'View Tracking',
                                        onPressed: track,
                                      ),
                                    ],
                                    OrderStage.cancelled => [
                                      PrimaryButton(
                                        label: 'Buy Again',
                                        onPressed: buyAgain,
                                      ),
                                    ],
                                    OrderStage.atShop => [
                                      PrimaryButton(
                                        label: 'Track Order',
                                        onPressed: track,
                                      ),
                                      SizedBox(height: 16.h),
                                      SecondaryButton(
                                        label: 'Cancel Order',
                                        onPressed: cancel,
                                      ),
                                    ],
                                    OrderStage.onTheWay => [
                                      PrimaryButton(
                                        label: 'Track Order',
                                        onPressed: track,
                                      ),
                                    ],
                                  },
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

  /// "Home · street, city", plus who receives it and courier notes when
  /// the order carries them.
  static String _addressText(ShippingAddress a) => [
    [a.label, a.full].where((s) => s.isNotEmpty).join(' · '),
    [a.recipientName, a.phone].where((s) => s.isNotEmpty).join(' · '),
    a.deliveryNotes,
  ].where((s) => s.isNotEmpty).join('\n');

  static String _statusText(PlacedOrder o, DateTime now) {
    // Server orders: the backend's status, no synthetic arrival time.
    if (o.server case final s?) {
      return '${s.statusLabel} · order #${s.orderNumber} · '
          'placed ${formatDate(o.placedAt)}, ${formatClock(o.placedAt)}';
    }
    final arrival = formatClock(o.arrivalAt);
    return switch (o.stageAt(now)) {
      OrderStage.atShop => 'Preparing at the shop · arriving $arrival',
      OrderStage.onTheWay => 'On the way · arriving $arrival',
      OrderStage.delivered => 'Delivered ${formatDate(o.arrivalAt)}, $arrival',
      OrderStage.cancelled =>
        'Cancelled ${formatDate(o.cancelledAt!)}, '
            '${formatClock(o.cancelledAt!)} · refunded',
    };
  }
}

/// A Checkout-style section: Medium 16 title (38 to the content), the
/// content (Regular 14), then a faint divider with 15 below.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body, this.icon});

  final String title;
  final String body;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TopAlignedBox(
          minHeight: 38.h,
          child: Text(title, style: AppTextStyles.fieldLabel),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Padding(
                padding: EdgeInsets.only(top: 2.h),
                child: SvgPicture.asset(icon!, width: 16.w, height: 16.w),
              ),
              SizedBox(width: 4.w),
            ],
            Expanded(child: Text(body, style: AppTextStyles.bodySmall)),
          ],
        ),
        SizedBox(height: 16.h),
        SvgPicture.asset(
          AppAssets.dividerFaint,
          width: double.infinity,
          height: 1,
          fit: BoxFit.fill,
        ),
        SizedBox(height: 15.h),
      ],
    );
  }
}
