import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../ai/presentation/scan.dart';
import '../../../../core/backend/live_sync.dart';
import '../../../../core/utils/currency.dart';
import '../cubit/catalog_cubit.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../filter/presentation/models/filter_criteria.dart';
import '../../../filter/presentation/widgets/filter_sheet.dart';
import '../../../favorites/presentation/screens/product_list_screen.dart';
import '../models/home_catalog.dart';
import '../models/home_models.dart';
import '../widgets/category_chips.dart';
import '../widgets/collection_card.dart';
import '../widgets/featured_product_card.dart';
import '../widgets/home_header.dart';
import '../../../../core/widgets/glass_app_bar.dart';

/// Figma: Home (1:7575) — frame 428x926.
///
/// Vertical scroll content below the safe area with the frosted bottom bar
/// floating on top (12 above the home indicator). Gaps are Figma top-to-top
/// distances, so sections land on their Figma positions.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Card pitch: 270 card + 6 gap = 276 of the 428 frame width.
  static const double _carouselViewport = 276 / 428;

  // Demo: Figma centers the second card. Live: start at the first.
  late final PageController _carousel = PageController(
    viewportFraction: _carouselViewport,
    initialPage: _isLive ? 0 : HomeCatalog.initialFeaturedIndex,
  );

  CategoryKind _category = CategoryKind.all;
  late FilterCriteria _filter = _isLive
      ? FilterCriteria.allOf(_priceDomain)
      : const FilterCriteria();

  CatalogCubit? get _catalog => CatalogCubit.maybeOf(context);

  bool get _isLive => _catalog?.isLive ?? false;

  /// Live: the slider spans the real catalog's prices in its currency.
  PriceDomain get _priceDomain => switch (_catalog) {
    final c? when c.isLive => PriceDomain.forPrices(
      c.state.all.map((p) => p.price),
      c.state.currency,
    ),
    _ => PriceDomain.figma,
  };

  @override
  void dispose() {
    _carousel.dispose();
    super.dispose();
  }

  void _onCategorySelected(Category category) {
    if (category.isAction) {
      context.push(AppRoutes.ai);
      return;
    }
    // Tapping "All" while it is already selected opens the Filter sheet.
    if (category.kind == CategoryKind.all && _category == CategoryKind.all) {
      _openFilter();
      return;
    }
    setState(() => _category = category.kind);
    if (category.kind == CategoryKind.all) return;
    // The chip stays selected; its products open as a list.
    final catalog = _catalog;
    final live = catalog != null && catalog.isLive;
    final kind = category.kind;
    context.push(
      AppRoutes.products,
      extra: ProductListArgs(
        title: category.label,
        products: live ? const [] : HomeCatalog.inCategory(kind),
        load: live ? () => catalog.inCategory(kind) : null,
        emptyMessage:
            'No ${category.label.toLowerCase()} yet — check back soon.',
      ),
    );
  }

  Future<void> _openFilter() async {
    final domain = _priceDomain;
    final applied = await showFilterSheet(
      context,
      initial: _filter,
      domain: domain,
    );
    if (applied == null || !mounted) return;
    setState(() => _filter = applied);
    final p = applied.price;
    final tags = applied.categories.isEmpty
        ? ''
        : ' · ${applied.categories.join(', ')}';
    final prefix = currencyPrefix(domain.currency);
    final range = '$prefix${p.start.round()} – $prefix${p.end.round()}$tags';
    final catalog = _catalog;
    if (catalog != null && catalog.isLive) {
      // The server filters; the count isn't known until it answers.
      context.push(
        AppRoutes.products,
        extra: ProductListArgs(
          title: 'Filtered results',
          subtitle: range,
          load: () => catalog.filtered(
            min: p.start,
            max: p.end,
            categories: applied.categories,
          ),
          emptyMessage: 'Nothing matches these filters.',
        ),
      );
      return;
    }
    final products = HomeCatalog.filtered(
      min: p.start,
      max: p.end,
      categories: applied.categories,
    );
    context.push(
      AppRoutes.products,
      extra: ProductListArgs(
        title: 'Filtered results',
        products: products,
        subtitle: '${products.length} items · $range',
        emptyMessage: 'Nothing matches these filters.',
      ),
    );
  }

  void _openProduct(Product product) =>
      context.push(AppRoutes.productDetails, extra: product);

  void _openCart() => context.push(AppRoutes.cart);

  void _openProfile() => context.push(AppRoutes.profile);

  /// Card basket button: adds to the cart. Figma shows no feedback, so a
  /// brief snackbar confirms it (with a shortcut to the cart).
  void _addToCart(Product product) {
    if (!product.isInStock) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('${product.name} is out of stock')),
        );
      return;
    }
    context.read<CartCubit>().add(product);
    // Float above the bottom bar (and its raised Scan button).
    final aboveNav =
        MediaQuery.paddingOf(context).bottom +
        12.h +
        AppBottomNavBar.barHeight +
        AppBottomNavBar.scanOverhang +
        8.h;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${product.name} added to cart'),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.fromLTRB(24.w, 0, 24.w, aboveNav),
          action: SnackBarAction(label: 'View', onPressed: _openCart),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final navBottom = bottomInset + 12.h;
    final catalog =
        context.watch<CatalogCubit?>()?.state ?? CatalogCubit.demoState;
    final featured = catalog.featured;
    final newCollections = catalog.newCollections;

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
              top: 13.h, // avatar top 60 = status bar 47 + 13
              appBar: HomeHeader(
                onProfilePressed: _openProfile,
                onNotificationsPressed: () =>
                    context.push(AppRoutes.notifications),
                onBasketPressed: _openCart,
              ),
              child: SafeArea(
                bottom: false,
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                    top: 13.h, // avatar top 60 = status bar 47 + 13
                    bottom: navBottom + AppBottomNavBar.barHeight + 16.h,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _inset(
                        TopAlignedBox(
                          minHeight: 94.h, // header 60 → headline 154
                          child: HomeHeader.slot,
                        ),
                      ),
                      _inset(
                        TopAlignedBox(
                          minHeight: 104.h, // headline 154 → categories 258
                          // Tapping the headline opens Search (no search
                          // button exists in the Figma Home design).
                          child: Semantics(
                            button: true,
                            hint: 'Opens search',
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => context.push(AppRoutes.search),
                              child: Text(
                                'Create Your\nPerfect Home Vibe',
                                style: AppTextStyles.displayMedium,
                              ),
                            ),
                          ),
                        ),
                      ),
                      CategoryChips(
                        categories: HomeCatalog.categories,
                        selected: _category,
                        onSelected: _onCategorySelected,
                      ),
                      SizedBox(height: 16.h), // categories end 325 → cards 341
                      SizedBox(
                        height: FeaturedProductCard.designHeight.w,
                        child: switch (catalog.status) {
                          CatalogStatus.loading => const Center(
                            child: CircularProgressIndicator(),
                          ),
                          CatalogStatus.failed => _CatalogMessage(
                            message:
                                catalog.error ?? 'Could not load the store.',
                            onRetry: () =>
                                context.read<LiveSync?>()?.reloadCatalog() ??
                                _catalog?.load(),
                          ),
                          CatalogStatus.ready when featured.isEmpty =>
                            const _CatalogMessage(
                              message: 'No featured products yet.',
                            ),
                          CatalogStatus.ready => PageView.builder(
                            controller: _carousel,
                            clipBehavior: Clip.none,
                            itemCount: featured.length,
                            itemBuilder: (context, i) => Center(
                              child: FeaturedProductCard(
                                product: featured[i],
                                onAddToBasket: () => _addToCart(featured[i]),
                                onTap: () => _openProduct(featured[i]),
                              ),
                            ),
                          ),
                        },
                      ),
                      SizedBox(height: 69.h), // cards end 660 → section 729
                      _inset(
                        TopAlignedBox(
                          minHeight: 36.h, // section 729 → list 765
                          child: _SectionHeader(
                            title: 'New collections',
                            onSeeAll: () => context.push(
                              AppRoutes.products,
                              extra: ProductListArgs(
                                title: 'All products',
                                products: catalog.all,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        height: CollectionCard.height,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.symmetric(horizontal: 24.w),
                          itemCount: newCollections.length,
                          separatorBuilder: (_, __) => SizedBox(width: 10.w),
                          itemBuilder: (context, i) => CollectionCard(
                            product: newCollections[i],
                            onTap: () => _openProduct(newCollections[i]),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: navBottom,
              child: Center(
                child: AppBottomNavBar(
                  currentTab: AppTab.home,
                  onTabSelected: (tab) {
                    switch (tab) {
                      case AppTab.home:
                        break; // already here
                      case AppTab.bag:
                        // Figma: Bag tab = order history (cart = basket button).
                        context.push(AppRoutes.orderHistory);
                      case AppTab.profile:
                        _openProfile();
                      case AppTab.favorites:
                        context.push(AppRoutes.favorites);
                    }
                  },
                  onScanPressed: () => Scan.start(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _inset(Widget child) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 24.w),
    child: child,
  );
}

/// Loading failed / nothing to show in a catalog section (live builds).
class _CatalogMessage extends StatelessWidget {
  const _CatalogMessage({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 48.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary,
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}

/// "New collections" (SemiBold 18) ··· "See All" (Regular 16, 2px lower).
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onSeeAll});

  final String title;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.sectionTitle),
        const Spacer(),
        Padding(
          padding: EdgeInsets.only(top: 2.h),
          child: Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onSeeAll,
              child: Text('See All', style: AppTextStyles.textAction),
            ),
          ),
        ),
      ],
    );
  }
}
