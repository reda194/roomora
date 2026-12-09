import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/segmented_tabs.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../../../cart/presentation/widgets/cart_item_card.dart';
import '../cubit/orders_cubit.dart';

/// Figma: Order history (1:10218 empty "Order completed"; list 1:10267).
///
/// "History" header, a "Track your order | Order completed" tab pill at
/// y 135, "List your order" (y 204), then either the tab's orders (read-only
/// cart cards) or the empty state (title y 435, subtitle y 469). The
/// floating bottom bar shows the Bag tab selected — in Figma, Bag = orders.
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
        // TODO: open the wishlist once it is designed.
        break;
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
            SafeArea(
              bottom: false,
              child: BlocBuilder<OrdersCubit, List<PlacedOrder>>(
                builder: (context, _) {
                  final orders = context.read<OrdersCubit>().withStatus(
                    _status,
                  );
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
                        _header(),
                        SizedBox(height: 24.h), // header end 111 → tabs 135
                        SegmentedTabs(
                          // Figma: "Track you order" (copy slip).
                          labels: const ['Track your order', 'Order completed'],
                          selectedIndex: _status.index,
                          onSelected: (i) =>
                              setState(() => _status = OrderStatus.values[i]),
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
                            CartItemCard(
                              product: orders[i].order.product,
                              quantity: orders[i].order.quantity,
                              onDecrease: null,
                              onIncrease: null,
                              showStepper: false,
                              onTap: () => context.push(
                                AppRoutes.productDetails,
                                extra: orders[i].order.product,
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  );
                },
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
                  onScanPressed: () {
                    // TODO: open Scan once it is designed.
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
          Text('History', style: AppTextStyles.appBarTitle),
        ],
      ),
    );
  }
}
