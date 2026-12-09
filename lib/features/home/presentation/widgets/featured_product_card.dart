import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../models/home_models.dart';
import 'framed_image.dart';

/// Figma: "Product Card" (1:7647) — 270x319 white custom shape with a
/// 238x214 #F1F1F1 image area at (16, 16), name at (16, 248), price at
/// (16, 279) and a 53px black basket button at (201, 248).
///
/// All internals scale with `.w` so the custom shapes keep their proportions.
class FeaturedProductCard extends StatelessWidget {
  const FeaturedProductCard({
    super.key,
    required this.product,
    required this.onAddToBasket,
    this.onTap,
  });

  final Product product;
  final VoidCallback onAddToBasket;
  final VoidCallback? onTap;

  static const double designWidth = 270;
  static const double designHeight = 319;

  /// Default photo slot = the inner image area (Rectangle 24919's path box).
  static const Rect _defaultFrame = Rect.fromLTWH(
    (16 + 238 * 0.0133) / designWidth,
    16 / designHeight,
    231.853 / designWidth,
    214 / designHeight,
  );

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: designWidth.w,
        height: designHeight.w,
        child: Stack(
          children: [
            // Rectangle 24918: inset 0 / 0.86% / 0 / 0.92%.
            Positioned(
              left: designWidth * 0.0092.w,
              right: designWidth * 0.0086.w,
              top: 0,
              bottom: 0,
              child: SvgPicture.asset(
                AppAssets.productCardBg,
                fit: BoxFit.fill,
              ),
            ),
            // Rectangle 24919: 238x214 at (16, 16), inset 1.33% / 1.25%.
            Positioned(
              left: (16 + 238 * 0.0133).w,
              top: 16.w,
              width: 231.853.w,
              height: 214.w,
              child: SvgPicture.asset(
                AppAssets.productImageBg,
                fit: BoxFit.fill,
              ),
            ),
            Positioned.fill(
              child: FramedImage(
                asset: product.image,
                frame: product.imageFrame ?? _defaultFrame,
              ),
            ),
            Positioned(
              left: 16.w,
              top: 248.w,
              right: 76.w, // leave room for the 53px button + gap
              child: Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.productName,
              ),
            ),
            Positioned(
              left: 16.w,
              top: 279.w,
              child: Text(product.formattedPrice, style: AppTextStyles.price),
            ),
            Positioned(
              left: 201.w,
              top: 248.w,
              child: Semantics(
                button: true,
                label: 'Add ${product.name} to basket',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onAddToBasket,
                  child: SizedBox.square(
                    dimension: 53.w,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SvgPicture.asset(
                          AppAssets.circleBlack,
                          width: 53.w,
                          height: 53.w,
                        ),
                        SvgPicture.asset(
                          AppAssets.basketWhite,
                          width: 28.w,
                          height: 28.w,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
