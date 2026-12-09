import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../home/presentation/models/home_models.dart';
import '../widgets/product_grid.dart';

/// Route `extra` for [ProductListScreen].
class ProductListArgs {
  const ProductListArgs({
    required this.title,
    required this.products,
    this.subtitle,
    this.emptyMessage = 'Nothing here yet — check back soon.',
  });

  final String title;
  final List<Product> products;

  /// e.g. "6 items", or the active filter.
  final String? subtitle;
  final String emptyMessage;
}

/// A titled product grid — not in Figma; the Favorites layout (1:9406)
/// reused for search results, "See all", category chips and filters.
class ProductListScreen extends StatelessWidget {
  const ProductListScreen({super.key, required this.args});

  final ProductListArgs args;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final subtitle =
        args.subtitle ??
        '${args.products.length} '
            '${args.products.length == 1 ? 'item' : 'items'}';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
                child: SizedBox(
                  height: 48.w,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AppBackButton(
                          onPressed: () => context.canPop()
                              ? context.pop()
                              : context.go(AppRoutes.home),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 56.w),
                        child: Text(
                          args.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.appBarTitle,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 16.h),
                child: Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption,
                ),
              ),
              Expanded(
                child: args.products.isEmpty
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 48.w),
                          child: Text(
                            args.emptyMessage,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodySecondary,
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          24.w,
                          0,
                          24.w,
                          bottomInset + 16.h,
                        ),
                        child: ProductGrid(
                          products: args.products,
                          onOpen: (p) =>
                              context.push(AppRoutes.productDetails, extra: p),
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
