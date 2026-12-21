import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../home/presentation/models/home_models.dart';
import '../../../home/presentation/widgets/framed_image.dart';
import '../cubit/favorites_cubit.dart';

/// Figma 2-column product grid (Favorites 1:9406, AI results 1:11394):
/// 181x192 tiles 17.7 apart, rows every 263.9; name (Regular 14/1.55) at
/// 203 and price (Medium 16/1.3) under it; a 32px like button at (137, 12).
/// Hearts reflect and toggle the app-scoped [FavoritesCubit].
class ProductGrid extends StatelessWidget {
  const ProductGrid({super.key, required this.products, required this.onOpen});

  final List<Product> products;
  final ValueChanged<Product> onOpen;

  static const double tileWidth = 181.163;
  static const double rowPitch = 263.93;

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesCubit>();
    final rows = <Widget>[];
    for (var i = 0; i < products.length; i += 2) {
      Widget cell(int j) => j < products.length
          ? ProductGridCard(
              product: products[j],
              liked: favorites.contains(products[j].id),
              onTap: () => onOpen(products[j]),
              onLike: () => favorites.toggle(products[j]),
            )
          : SizedBox(width: tileWidth.w);
      rows.add(
        SizedBox(
          height: rowPitch.w,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [cell(i), cell(i + 1)],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class ProductGridCard extends StatelessWidget {
  const ProductGridCard({
    super.key,
    required this.product,
    required this.liked,
    required this.onTap,
    required this.onLike,
  });

  final Product product;
  final bool liked;
  final VoidCallback onTap;
  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) {
    final w = ProductGrid.tileWidth.w;
    return SizedBox(
      width: w,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: w,
              height: 192.21.w,
              child: Stack(
                children: [
                  // Figma: the tile image is inset 1.07% top / 1.21% bottom.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 2.06.w,
                    height: 187.82.w,
                    child: _Tile(product: product),
                  ),
                  Positioned(
                    left: 137.w,
                    top: 12.w,
                    child: LikeButton(
                      liked: liked,
                      productName: product.name,
                      onTap: onLike,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 11.05.w), // tile 192.2 → name 203.3
            Text(
              product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.listItem,
            ),
            Text(product.formattedPrice, style: AppTextStyles.gridPrice),
          ],
        ),
      ),
    );
  }
}

/// Figma's composed tile when there is one; otherwise the product photo on
/// a rounded #F1F1F1 tile.
class _Tile extends StatelessWidget {
  const _Tile({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final grid = product.gridImage;
    if (grid != null) {
      if (ProductPhoto.isNetwork(grid)) {
        return ProductPhoto(grid, fit: BoxFit.fill);
      }
      return Image.asset(grid, fit: BoxFit.fill, excludeFromSemantics: true);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(32.r),
      child: ColoredBox(
        color: AppColors.surfaceMuted,
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: FramedImage(
            asset: product.image,
            frame: const Rect.fromLTWH(0, 0, 1, 1),
          ),
        ),
      ),
    );
  }
}

/// Figma "Like Button": 32px black-6% circle with a black heart; an
/// outline heart when not liked.
class LikeButton extends StatelessWidget {
  const LikeButton({
    super.key,
    required this.liked,
    required this.productName,
    required this.onTap,
  });

  final bool liked;
  final String productName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // Its own node, so it isn't merged into the card's tap target.
      container: true,
      button: true,
      toggled: liked,
      label: liked
          ? 'Remove $productName from favorites'
          : 'Add $productName to favorites',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: liked
            ? SvgPicture.asset(AppAssets.likeButton, width: 32.w, height: 32.w)
            : Container(
                width: 32.w,
                height: 32.w,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.navInactive,
                  shape: BoxShape.circle,
                ),
                child: SvgPicture.asset(
                  AppAssets.navHeart,
                  width: 18.w,
                  height: 18.w,
                ),
              ),
      ),
    );
  }
}
