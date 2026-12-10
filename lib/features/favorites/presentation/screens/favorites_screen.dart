import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../ai/presentation/scan.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/routing/tab_navigation.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/cart_icon_button.dart';
import '../../../../core/widgets/glass_app_bar.dart';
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
    final topInset = MediaQuery.paddingOf(context).top;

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
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(
            title: 'Favorites',
            onBack: back,
            actions: [
              CartIconButton(onTap: () => context.push(AppRoutes.cart)),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              BlocBuilder<FavoritesCubit, List<Product>>(
                builder: (context, products) => products.isEmpty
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
                                'Tap the heart on a product to save it here.',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.listItem.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    // Full-height scroll so products slide under the glass
                    // bar; the top padding parks the first row below it.
                    : SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          24.w,
                          topInset + 16.h + GlassAppBar.rowHeight + 24.h,
                          24.w,
                          navBottom + AppBottomNavBar.barHeight + 16.h,
                        ),
                        child: ProductGrid(
                          products: products,
                          onOpen: (p) =>
                              context.push(AppRoutes.productDetails, extra: p),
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
                    onScanPressed: () => Scan.start(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
