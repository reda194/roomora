import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/backend/api_client.dart';
import '../../../home/presentation/models/home_models.dart';
import '../widgets/product_grid.dart';

/// Route `extra` for [ProductListScreen].
class ProductListArgs {
  const ProductListArgs({
    required this.title,
    this.products = const [],
    this.load,
    this.subtitle,
    this.emptyMessage = 'Nothing here yet — check back soon.',
  });

  final String title;

  /// A ready list (demo fixtures).
  final List<Product> products;

  /// Fetches the list from the backend instead (live builds); the screen
  /// shows loading, empty and error (with retry) states.
  final Future<List<Product>> Function()? load;

  /// e.g. "6 items", or the active filter.
  final String? subtitle;
  final String emptyMessage;
}

/// A titled product grid — not in Figma; the Favorites layout (1:9406)
/// reused for search results, "See all", category chips and filters.
class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key, required this.args});

  final ProductListArgs args;

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  Future<List<Product>>? _future;

  ProductListArgs get args => widget.args;

  @override
  void initState() {
    super.initState();
    _future = args.load?.call();
  }

  void _retry() => setState(() => _future = args.load?.call());

  @override
  Widget build(BuildContext context) {
    final future = _future;
    if (future == null) return _buildWith(context, args.products);
    return FutureBuilder<List<Product>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildWith(
            context,
            const [],
            message: errorMessage(snapshot.error),
            onRetry: _retry,
          );
        }
        if (!snapshot.hasData) {
          return _buildWith(context, const [], loading: true);
        }
        return _buildWith(context, snapshot.data!);
      },
    );
  }

  /// User-facing text for a failed load (never raw exception text).
  static String errorMessage(Object? error) => error is ApiException
      ? error.userMessage
      : 'Could not load products. Try again.';

  Widget _buildWith(
    BuildContext context,
    List<Product> products, {
    bool loading = false,
    String? message,
    VoidCallback? onRetry,
  }) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final subtitle = loading || message != null
        ? ''
        : args.subtitle ??
              '${products.length} '
                  '${products.length == 1 ? 'item' : 'items'}';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(
            onBack: () =>
                context.canPop() ? context.pop() : context.go(AppRoutes.home),
            // Long collection names ellipsize clear of the back button.
            titleWidget: Padding(
              padding: EdgeInsets.symmetric(horizontal: 56.w),
              child: Text(
                args.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.appBarTitle,
              ),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
                  child: GlassAppBar.slot,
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
                  child: loading
                      ? const Center(child: CircularProgressIndicator())
                      : products.isEmpty
                      ? Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 48.w),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  message ?? args.emptyMessage,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.bodySecondary,
                                ),
                                if (onRetry != null)
                                  TextButton(
                                    onPressed: onRetry,
                                    child: const Text('Try again'),
                                  ),
                              ],
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          // Unclipped so items slide up under the glass app bar.
                          clipBehavior: Clip.none,
                          padding: EdgeInsets.fromLTRB(
                            24.w,
                            0,
                            24.w,
                            bottomInset + 16.h,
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
      ),
    );
  }
}
