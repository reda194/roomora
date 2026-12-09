import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/quantity_stepper.dart';
import '../../../home/presentation/models/home_models.dart';
import '../../../home/presentation/widgets/framed_image.dart';

/// Figma "Product Card" (Cart 1:7960…, Checkout 1:8739): 380x115 white,
/// radius 25; 115x99 #F1F1F1 image tile at (8, 8); name (Regular 20) at
/// (137, 27), price (SemiBold 18) at (137, 66); quantity stepper at
/// x 287 / y 75 (7.3 from the right with a 1-digit value).
class CartItemCard extends StatelessWidget {
  const CartItemCard({
    super.key,
    required this.product,
    required this.quantity,
    required this.onDecrease,
    required this.onIncrease,
    this.onTap,
    this.readOnly = false,
    this.selected = false,
  });

  /// Outlines the card (e.g. the order chosen for tracking). Drawn as a
  /// foreground decoration so it doesn't shift the Figma layout.
  final bool selected;

  final Product product;
  final int quantity;

  /// Read-only cards (placed orders): the stepper pill is shown, as in
  /// Figma, but cannot change the quantity.
  final bool readOnly;

  /// `null` disables the button (e.g. at the minimum quantity).
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  final VoidCallback? onTap;

  static double get height => 115.w;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(25.r),
        ),
        foregroundDecoration: selected
            ? BoxDecoration(
                border: Border.all(color: AppColors.primary, width: 1.5),
                borderRadius: BorderRadius.circular(25.r),
              )
            : null,
        child: Stack(
          children: [
            Positioned(
              left: 8.w,
              top: 8.w,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20.r),
                child: Container(
                  width: 115.w,
                  height: 99.w,
                  color: AppColors.surfaceMuted,
                  child: FramedImage(
                    asset: product.image,
                    frame:
                        product.imageFrame ?? const Rect.fromLTWH(0, 0, 1, 1),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 137.w,
              top: 27.w,
              right: 16.w,
              child: Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.productNameLarge,
              ),
            ),
            Positioned(
              left: 137.w,
              top: 66.w,
              child: Text(product.formattedPrice, style: AppTextStyles.price),
            ),
            // Right-anchored so 2-digit quantities grow inward.
            Positioned(
              right: 7.3.w,
              bottom: 8.w,
              child: QuantityStepper(
                value: quantity,
                onDecrease: onDecrease,
                onIncrease: onIncrease,
                readOnly: readOnly,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
