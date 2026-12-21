import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../ai/presentation/scan.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/segmented_tabs.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../../../cart/presentation/widgets/cart_item_card.dart';
import '../cubit/orders_cubit.dart';

/// Figma: Order history (1:10218 empty "Order completed"; list 1:10267;
/// "Track your order" 1:10390 → 1:10464).
///
/// "History" header, a "Track your order | Order completed" tab pill at
/// y 135, "List your order" (y 204), then either the tab's orders (read-only
/// cart cards) or the empty state (title y 435, subtitle y 469). On "Track
/// your order", tapping a card picks it and enables "Track Now" (16 below
/// the list; disabled black @10% until then). The floating bottom bar shows
/// the Bag tab selected — in Figma, Bag = orders.
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({
    super.key,
    this.initialStatus = OrderStatus.inProgress,
  });

  final OrderStatus initialStatus;

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  late OrderStatus _status = widget.initialStatus;

  /// Re-reads the clock so delivered orders move to "Order completed"
  /// while the screen is open.
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  /// The in-progress order picked for "Track Now".
  String? _selectedId;

  bool get _tracking => _status == OrderStatus.inProgress;

  void _onOrderTap(PlacedOrder order) {
    if (_tracking) {
      setState(() => _selectedId = _selectedId == order.id ? null : order.id);
    } else {
      context.push(AppRoutes.orderDetails, extra: order);
    }
  }

  /// Server orders have no live tracking yet; their details show the
  /// status reported by the backend instead.
  void _trackNow(PlacedOrder order) => context.push(
    order.canTrack ? AppRoutes.trackOrder : AppRoutes.orderDetails,
    extra: order,
  );

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  void _onTab(AppTab tab) {
    switch (tab) {
      case AppTab.home:
        context.go(AppRoutes.home);
      case AppTab.bag:
        break; // already here
      case AppTab.profile:
        context.push(AppRoutes.profile);
      case AppTab.favorites:
        context.push(AppRoutes.favorites);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final navBottom = bottomInset + 12.h;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          // Fill the screen so the floating bar stays at the bottom even
          // when the content is shorter than the viewport.
          fit: StackFit.expand,
          children: [
            GlassAppBarOverlay(
              appBar: GlassAppBar(title: 'History', onBack: _back),
              child: SafeArea(
                bottom: false,
                child: BlocBuilder<OrdersCubit, List<PlacedOrder>>(
                  builder: (context, _) {
                    final orders = context.read<OrdersCubit>().withStatus(
                      _status,
                    );
                    final selected = _tracking
                        ? orders.where((o) => o.id == _selectedId).firstOrNull
                        : null;
                    return SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        24.w,
                        16.h,
                        24.w,
                        navBottom + AppBottomNavBar.barHeight + 16.h,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GlassAppBar.slot,
                          SizedBox(height: 24.h), // header end 111 → tabs 135
                          SegmentedTabs(
                            // Figma: "Track you order" (copy slip).
                            labels: const [
                              'Track your order',
                              'Order completed',
                            ],
                            selectedIndex: _status.index,
                            onSelected: (i) => setState(() {
                              _status = OrderStatus.values[i];
                              _selectedId = null;
                            }),
                          ),
                          SizedBox(height: 16.h), // tabs end 188 → title 204
                          if (orders.isEmpty)
                            ..._emptyState()
                          else ...[
                            TopAlignedBox(
                              minHeight: 44.h,
                              child: Text(
                                'List your order',
                                style: AppTextStyles.listTitle,
                              ),
                            ),
                            for (var i = 0; i < orders.length; i++) ...[
                              if (i > 0) SizedBox(height: 16.h),
                              // Not in Figma (single-item orders only): a
                              // cart order lists every item under a caption.
                              if (_caption(orders[i]) case final caption?)
                                Padding(
                                  padding: EdgeInsets.only(bottom: 8.h),
                                  child: Text(
                                    caption,
                                    style: AppTextStyles.caption.copyWith(
                                      color: orders[i].isCancelled
                                          ? AppColors.error
                                          : null,
                                    ),
                                  ),
                                ),
                              for (final (j, line)
                                  in orders[i].order.lines.indexed) ...[
                                if (j > 0) SizedBox(height: 8.h),
                                CartItemCard(
                                  product: line.product,
                                  quantity: line.quantity,
                                  onDecrease: null,
                                  onIncrease: null,
                                  readOnly: true,
                                  // Figma has no "selected" style; outline
                                  // only when several orders make the
                                  // choice unclear.
                                  selected:
                                      orders.length > 1 &&
                                      orders[i].id == selected?.id,
                                  onTap: () => _onOrderTap(orders[i]),
                                ),
                              ],
                            ],
                            if (_tracking) ...[
                              SizedBox(height: 16.h), // card end → 379
                              PrimaryButton(
                                label: 'Track Now',
                                onPressed: selected == null
                                    ? null
                                    : () => _trackNow(selected),
                              ),
                            ],
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: navBottom,
              child: Center(
                child: AppBottomNavBar(
                  currentTab: AppTab.bag,
                  onTabSelected: _onTab,
                  onScanPressed: () => Scan.start(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Not in Figma: a line above an order's cards when it's a cart order
  /// ("3 items · \$447.80") or was cancelled.
  static String? _caption(PlacedOrder o) {
    if (o.server case final s?) {
      // Server orders: number, status and the server-calculated total.
      return '#${s.orderNumber} · ${s.statusLabel} · '
          '${o.order.itemCount} ${o.order.itemCount == 1 ? 'item' : 'items'}'
          ' · ${formatMoney(s.grandTotal, s.currency)}';
    }
    final parts = [
      if (o.isCancelled) 'Cancelled',
      if (o.order.lines.length > 1)
        '${o.order.itemCount} items · ${formatUsd(o.order.total)}',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// "List your order" (204) → title (435) → subtitle (469).
  List<Widget> _emptyState() => [
    TopAlignedBox(
      minHeight: 231.h,
      child: Text('List your order', style: AppTextStyles.listTitle),
    ),
    TopAlignedBox(
      minHeight: 34.h,
      alignment: Alignment.topCenter,
      child: Text(
        'Oops there is no Product!',
        textAlign: TextAlign.center,
        style: AppTextStyles.emptyTitle,
      ),
    ),
    // Figma's 331px box is a hair too narrow for Flutter's metrics (the
    // line wraps), so use the full content width, centred.
    Text(
      'The product you are looking for is not available',
      textAlign: TextAlign.center,
      style: AppTextStyles.listItem.copyWith(color: AppColors.textSecondary),
    ),
  ];
}
