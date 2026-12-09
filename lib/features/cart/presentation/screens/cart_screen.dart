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
import '../../../checkout/presentation/models/checkout_order.dart';
import '../cubit/cart_cubit.dart';
import '../widgets/cart_item_card.dart';
import '../widgets/swipe_reveal_delete.dart';

/// Figma: Cart (1:7938) and its swipe / summary state (1:8118) — 428x926.
///
/// Header (back, "Add to Cart" as in Figma, basket), a scrolling list of
/// [CartItemCard]s from y 135 (16 apart) — swipe an item right to reveal
/// its trash button — and a pinned white summary sheet from y 687 with
/// Sub Total, Shipping (FREE), Order total and "Continue". The list scrolls
/// under the sheet, as in Figma. Not in Figma: the empty-cart message.
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  /// Figma sheet: y 687 → bottom of the 926 frame.
  static double sheetHeight(BuildContext context) =>
      239.h - 34.h + MediaQuery.paddingOf(context).bottom;

  @override
  Widget build(BuildContext context) {
    void back() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: BlocBuilder<CartCubit, List<CartItem>>(
          builder: (context, items) {
            final cart = context.read<CartCubit>();
            return Stack(
              children: [
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
                        child: _Header(onBack: back),
                      ),
                      SizedBox(height: 24.h), // header end 111 → card 135
                      Expanded(
                        child: items.isEmpty
                            ? Center(
                                child: Text(
                                  'Your cart is empty',
                                  style: AppTextStyles.bodySecondary,
                                ),
                              )
                            : _CartList(
                                items: items,
                                cart: cart,
                                // Last item can scroll clear of the sheet.
                                bottomPadding: sheetHeight(context) + 16.h,
                              ),
                      ),
                    ],
                  ),
                ),
                if (items.isNotEmpty)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _SummarySheet(
                      subtotal: cart.subtotal,
                      // Checkout picks address, payment and voucher for
                      // the whole cart.
                      onContinue: () => context.push(
                        AppRoutes.checkout,
                        extra: CheckoutOrder(
                          lines: [
                            for (final i in items)
                              OrderLine(
                                product: i.product,
                                quantity: i.quantity,
                              ),
                          ],
                          fromCart: true,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CartList extends StatelessWidget {
  const _CartList({
    required this.items,
    required this.cart,
    required this.bottomPadding,
  });

  final List<CartItem> items;
  final CartCubit cart;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      // Horizontal overflow: a revealed card slides past the right edge.
      clipBehavior: Clip.none,
      padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, bottomPadding),
      itemCount: items.length,
      separatorBuilder: (_, __) => SizedBox(height: 16.h),
      itemBuilder: (context, i) {
        final item = items[i];
        final id = item.product.id;
        return SwipeRevealDelete(
          key: ValueKey(id),
          deleteLabel: 'Remove ${item.product.name}',
          onDelete: () => cart.remove(id),
          child: CartItemCard(
            product: item.product,
            quantity: item.quantity,
            onDecrease: item.quantity > CartItem.minQuantity
                ? () => cart.setQuantity(id, item.quantity - 1)
                : null,
            onIncrease: item.quantity < CartItem.maxQuantity
                ? () => cart.setQuantity(id, item.quantity + 1)
                : null,
            onTap: () =>
                context.push(AppRoutes.productDetails, extra: item.product),
          ),
        );
      },
    );
  }
}

/// Figma summary sheet (1:8250): white, top radius 24. Sub Total 703,
/// Shipping 738, dashed line 773, Order total 789, Continue button 824.
class _SummarySheet extends StatelessWidget {
  const _SummarySheet({required this.subtotal, required this.onContinue});

  final double subtotal;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final delivery = DeliveryPolicy.feeFor(subtotal);
    return Container(
      padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, bottomInset + 12.h),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TopAlignedBox(
            minHeight: 35.h, // Sub Total 703 → Shipping 738
            child: SummaryRow(label: 'Sub Total', value: formatUsd(subtotal)),
          ),
          TopAlignedBox(
            minHeight: 35.h, // Shipping 738 → dashed 773
            child: SummaryRow(
              label: 'Shipping',
              value: delivery == 0 ? 'FREE' : formatUsd(delivery),
            ),
          ),
          SvgPicture.asset(
            AppAssets.dividerDashed,
            width: double.infinity,
            height: 1,
            fit: BoxFit.fill,
          ),
          SizedBox(height: 15.h), // dashed 773 → total 789
          TopAlignedBox(
            minHeight: 35.h, // total 789 → button 824
            child: SummaryRow(
              label: 'Order total',
              value: formatUsd(subtotal + delivery),
              labelStyle: AppTextStyles.summaryStrong,
            ),
          ),
          PrimaryButton(label: 'Continue', onPressed: onContinue),
        ],
      ),
    );
  }
}

/// Back (left), "Add to Cart" (centred, as in Figma), basket (right).
class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48.w,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: AppBackButton(onPressed: onBack),
          ),
          Text('Add to Cart', style: AppTextStyles.appBarTitle),
          // Decorative here — this screen *is* the cart.
          Align(
            alignment: Alignment.centerRight,
            child: ExcludeSemantics(
              child: SizedBox.square(
                dimension: 48.w,
                child: Stack(
                  children: [
                    SvgPicture.asset(
                      AppAssets.iconButtonBg,
                      width: 48.w,
                      height: 48.w,
                    ),
                    Positioned(
                      left: (12 + 2).w,
                      top: (12 + 2).w,
                      child: SvgPicture.asset(
                        AppAssets.bagOutline,
                        width: 19.5859.w,
                        height: 20.7218.w,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
