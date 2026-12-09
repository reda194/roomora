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
import '../../../../core/widgets/app_back_button.dart';
import '../cubit/cart_cubit.dart';
import '../widgets/cart_item_card.dart';

/// Figma: Cart (1:7938) — frame 428x926.
///
/// Header (back, "Add to Cart" as in Figma, basket) then a scrolling list
/// of [CartItemCard]s from y 135, 16 apart. Not in Figma: swipe left to
/// remove an item, and an empty-cart message.
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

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
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
                child: _Header(onBack: back),
              ),
              SizedBox(height: 24.h), // header end 111 → first card 135
              Expanded(
                child: BlocBuilder<CartCubit, List<CartItem>>(
                  builder: (context, items) {
                    if (items.isEmpty) {
                      return Center(
                        child: Text(
                          'Your cart is empty',
                          style: AppTextStyles.bodySecondary,
                        ),
                      );
                    }
                    final cart = context.read<CartCubit>();
                    return ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        24.w,
                        0,
                        24.w,
                        bottomInset + 16.h,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => SizedBox(height: 16.h),
                      itemBuilder: (context, i) {
                        final item = items[i];
                        final id = item.product.id;
                        return Dismissible(
                          key: ValueKey(id),
                          direction: DismissDirection.endToStart,
                          background: const _RemoveBackground(),
                          onDismissed: (_) => cart.remove(id),
                          child: CartItemCard(
                            product: item.product,
                            quantity: item.quantity,
                            onDecrease: item.quantity > CartItem.minQuantity
                                ? () => cart.setQuantity(id, item.quantity - 1)
                                : null,
                            onIncrease: item.quantity < CartItem.maxQuantity
                                ? () => cart.setQuantity(id, item.quantity + 1)
                                : null,
                            onTap: () => context.push(
                              AppRoutes.productDetails,
                              extra: item.product,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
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

class _RemoveBackground extends StatelessWidget {
  const _RemoveBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: EdgeInsets.only(right: 24.w),
      child: Text('Remove', style: AppTextStyles.destructiveAction),
    );
  }
}
