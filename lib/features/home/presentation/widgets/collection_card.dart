import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../models/home_models.dart';
import 'framed_image.dart';

/// Figma: "New collections" Product Card (1:7692) — 284x115 white, radius 25;
/// 115x99 #F1F1F1 image tile (radius 20) at (8, 8); name at (137, 29),
/// price at (137, 65).
class CollectionCard extends StatelessWidget {
  const CollectionCard({super.key, required this.product, this.onTap});

  final Product product;
  final VoidCallback? onTap;

  static double get height => 115.w;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 284.w,
        height: height,
        padding: EdgeInsets.all(8.w),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(25.r),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20.r),
              child: Container(
                width: 115.w,
                height: 99.w,
                color: AppColors.surfaceMuted,
                child: FramedImage(
                  asset: product.image,
                  frame: product.imageFrame ?? const Rect.fromLTWH(0, 0, 1, 1),
                ),
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Padding(
                // Name top 29 = 8 padding + 21.
                padding: EdgeInsets.only(top: 21.w, right: 4.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.productName,
                    ),
                    SizedBox(height: 12.w),
                    Text(product.formattedPrice, style: AppTextStyles.price),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
