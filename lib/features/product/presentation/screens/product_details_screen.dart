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
import '../../../../core/widgets/cart_icon_button.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../home/presentation/models/home_models.dart';
import '../../../home/presentation/widgets/framed_image.dart';

/// Figma: Detail Product (1:8661) — frame 428x926.
///
/// Scrollable details above a pinned price / "Add to Cart" bar. Vertical
/// gaps are Figma top-to-top distances (via [TopAlignedBox]) so text
/// metrics don't drift sections off their Figma positions.
class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({super.key, required this.product});

  final Product product;

  /// Figma clips the description to 121px (~5 lines of 16/1.5).
  static const int descriptionMaxLines = 5;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  bool _following = false;

  Product get _product => widget.product;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  void _openCart() => context.push(AppRoutes.cart);

  /// Adds the product to the cart, then continues to Checkout for it (the
  /// next screen in the Figma flow).
  void _addToCart() {
    if (!_product.isInStock) return;
    context.read<CartCubit>().add(_product);
    context.push(AppRoutes.checkout, extra: _product);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(
            title: 'Details',
            onBack: _back,
            actions: [CartIconButton(onTap: _openCart)],
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GlassAppBar.slot,
                        SizedBox(height: 24.h), // header end 111 → image 135
                        _ImageCard(product: _product),
                        SizedBox(height: 21.h), // image end 459 → title 480
                        TopAlignedBox(
                          minHeight: 38.h, // title 480 → rating 518
                          child: Text(
                            _product.name,
                            style: AppTextStyles.productTitle,
                          ),
                        ),
                        TopAlignedBox(
                          minHeight: 34.h, // rating 518 → description 552
                          // Live products have no reviews backend: the
                          // slot shows real stock instead of a placeholder.
                          child: _product.rating != null
                              ? _Rating(product: _product)
                              : _StockStatus(product: _product),
                        ),
                        TopAlignedBox(
                          minHeight: 131.h, // description 552 → seller 683
                          child: Text(
                            _product.displayDescription,
                            maxLines: ProductDetailsScreen.descriptionMaxLines,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.description,
                          ),
                        ),
                        if (_product.seller case final seller?)
                          TopAlignedBox(
                            minHeight: 56.h, // seller 683 → divider 739
                            child: _SellerRow(
                              seller: seller,
                              following: _following,
                              onFollow: () =>
                                  setState(() => _following = !_following),
                            ),
                          ),
                        SvgPicture.asset(
                          AppAssets.dividerFaint,
                          width: double.infinity,
                          height: 1,
                          fit: BoxFit.fill,
                        ),
                        SizedBox(height: 24.h),
                      ],
                    ),
                  ),
                ),
                // Price Container: price column 804–868.4 and button 808–864
                // share the centre y≈836; column bottom = indicator 34 + 23.6.
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    24.w,
                    0,
                    24.w,
                    bottomInset + 23.6.h,
                  ),
                  child: _PriceBar(
                    price: _product.formattedPrice,
                    onAddToCart: _product.isInStock ? _addToCart : null,
                    label: _product.isInStock ? 'Add to Cart' : 'Out of Stock',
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

/// Figma "Product Image": 380x324 white card, radius 20, photo clipped.
class _ImageCard extends StatelessWidget {
  const _ImageCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final frame = product.detailImageFrame;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        width: double.infinity,
        height: 324.w,
        color: AppColors.card,
        child: frame != null
            ? FramedImage(asset: product.image, frame: frame)
            : Padding(
                padding: EdgeInsets.all(24.w),
                child: ProductPhoto(product.image),
              ),
      ),
    );
  }
}

/// Star (18.58x17.65), 8 gap, "4.8" (14) + " (251 Review)" (12, 40%).
class _Rating extends StatelessWidget {
  const _Rating({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final rating = product.rating ?? 0;
    return Semantics(
      label: 'Rated $rating from ${product.reviewCount} reviews',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(AppAssets.star, width: 18.5797.w, height: 17.6496.w),
          SizedBox(width: 8.w),
          Text.rich(
            TextSpan(
              text: rating.toStringAsFixed(1),
              style: AppTextStyles.ratingValue,
              children: [
                TextSpan(
                  text: ' (${product.reviewCount} Review)',
                  style: AppTextStyles.ratingCount,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Stock line for live products, from the backend's stock quantity.
class _StockStatus extends StatelessWidget {
  const _StockStatus({required this.product});

  static const int lowStock = 5;

  final Product product;

  @override
  Widget build(BuildContext context) {
    final stock = product.stockQuantity;
    final (text, color) = switch (stock) {
      null => ('In stock', AppColors.textSecondary),
      <= 0 => ('Out of stock', AppColors.error),
      < lowStock => ('Only $stock left', AppColors.error),
      _ => ('In stock', AppColors.textSecondary),
    };
    return Text(text, style: AppTextStyles.ratingValue.copyWith(color: color));
  }
}

/// Avatar (34), 12 gap, name + verified badge over follower count;
/// black "Follow" pill on the right.
class _SellerRow extends StatelessWidget {
  const _SellerRow({
    required this.seller,
    required this.following,
    required this.onFollow,
  });

  final Seller seller;
  final bool following;
  final VoidCallback onFollow;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipOval(
          child: Image.asset(
            seller.avatar,
            width: 34.w,
            height: 34.w,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      seller.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmallStrong,
                    ),
                  ),
                  if (seller.isVerified) ...[
                    SizedBox(width: 4.w),
                    SvgPicture.asset(
                      AppAssets.verified,
                      width: 12.w,
                      height: 12.w,
                      semanticsLabel: 'Verified',
                    ),
                  ],
                ],
              ),
              SizedBox(height: 2.h),
              Text(
                '${seller.followers} Followers',
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
        SizedBox(width: 12.w),
        Semantics(
          button: true,
          toggled: following,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onFollow,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 7.h),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(30.r),
              ),
              child: Text(
                following ? 'Following' : 'Follow',
                style: AppTextStyles.buttonSmall,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// "Price" (14/1.8, 40%) over the price (SemiBold 24); 179x56 black
/// "Add to Cart" pill with a 24px bag icon, 10 gap, Regular 16 label.
class _PriceBar extends StatelessWidget {
  const _PriceBar({
    required this.price,
    required this.onAddToCart,
    this.label = 'Add to Cart',
  });

  final String price;

  /// `null` disables the button (e.g. out of stock).
  final VoidCallback? onAddToCart;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Price', style: AppTextStyles.priceLabel),
            SizedBox(height: 8.h),
            Text(price, style: AppTextStyles.priceLarge),
          ],
        ),
        const Spacer(),
        SizedBox(
          width: 179.w,
          height: 56.h,
          child: FilledButton(
            onPressed: onAddToCart,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30.r),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  AppAssets.shoppingBagWhite,
                  width: 24.w,
                  height: 24.w,
                ),
                SizedBox(width: 10.w),
                Text(label, style: AppTextStyles.buttonRegular),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
