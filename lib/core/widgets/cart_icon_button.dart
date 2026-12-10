import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../constants/app_assets.dart';

/// Figma: 48px translucent circle with the Bag icon, at the end of a
/// header. Tapping runs [onTap] (usually opening the cart). With no
/// [onTap] it is decorative — e.g. on the Cart screen itself — and hidden
/// from screen readers.
class CartIconButton extends StatelessWidget {
  const CartIconButton({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final icon = SizedBox.square(
      dimension: 48.w,
      child: Stack(
        children: [
          SvgPicture.asset(AppAssets.iconButtonBg, width: 48.w, height: 48.w),
          // 24px icon slot at (12, 12); Bag inset 8.33% / 8.33%.
          Positioned(
            left: (12 + 2).w,
            top: (12 + 2).w,
            child: SvgPicture.asset(
              AppAssets.bagOutline,
              width: 19.5859.w,
              height: 20.7218.w,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return ExcludeSemantics(child: icon);
    return Semantics(
      button: true,
      label: 'Cart',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: icon,
      ),
    );
  }
}
