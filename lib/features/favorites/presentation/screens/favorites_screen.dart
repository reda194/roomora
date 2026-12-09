import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/routing/tab_navigation.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../home/presentation/models/home_models.dart';
import '../cubit/favorites_cubit.dart';
import '../widgets/product_grid.dart';

/// Figma: Favorites (1:9406) — 428x926.
///
/// Header (back, "Favorites", bag → Cart), the liked products in the
/// 2-column [ProductGrid] from y 135, and the floating bar with the heart
/// tab selected. Un-liking removes a product. Not in Figma: the empty state.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final navBottom = bottomInset + 12.h;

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
        body: Stack(
          fit: StackFit.expand,
          children: [
            SafeArea(
              bottom: false,
              child: BlocBuilder<FavoritesCubit, List<Product>>(
                builder: (context, products) => Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 24.h),
                      child: _Header(onBack: back),
                    ),
                    Expanded(
                      child: products.isEmpty
                          ? Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 48.w),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'No favorites yet',
                                      style: AppTextStyles.emptyTitle,
                                    ),
                                    SizedBox(height: 8.h),
                                    Text(
                                      'Tap the heart on a product to save '
                                      'it here.',
                                      textAlign: TextAlign.center,
                                      style: AppTextStyles.listItem.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : SingleChildScrollView(
                              padding: EdgeInsets.fromLTRB(
                                24.w,
                                0,
                                24.w,
                                navBottom + AppBottomNavBar.barHeight + 16.h,
                              ),
                              child: ProductGrid(
                                products: products,
                                onOpen: (p) => context.push(
                                  AppRoutes.productDetails,
                                  extra: p,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: navBottom,
              child: Center(
                child: AppBottomNavBar(
                  currentTab: AppTab.favorites,
                  onTabSelected: (tab) =>
                      openTab(context, tab, current: AppTab.favorites),
                  onScanPressed: () {
                    // TODO: open Scan once its purpose is decided.
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
          Text('Favorites', style: AppTextStyles.appBarTitle),
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              button: true,
              label: 'Cart',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => context.push(AppRoutes.cart),
                child: SizedBox.square(
                  dimension: 48.w,
                  child: Stack(
                    children: [
                      SvgPicture.asset(
                        AppAssets.iconButtonBg,
                        width: 48.w,
                        height: 48.w,
                      ),
                      // Figma: 24px Bag slot at (12, 12), inset 8.33%.
                      Positioned(
                        left: 14.w,
                        top: 14.w,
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
          ),
        ],
      ),
    );
  }
}
