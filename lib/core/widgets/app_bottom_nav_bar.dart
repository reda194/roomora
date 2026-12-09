import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../constants/app_assets.dart';
import '../theme/app_colors.dart';

/// Tabs of the main bottom navigation, left → right (Scan is separate).
enum AppTab { home, bag, favorites, profile }

/// Figma: "Bottom navigation bar" (Home, 1:7709) — floating frosted pill,
/// 388 wide, 8 padding, radius 80, white@40% with a 22px backdrop blur.
/// Four 56px circular items (selected = white, others = black@6%) and an
/// 80px Scan button centered and raised 25.5px above the bar.
class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.currentTab,
    required this.onTabSelected,
    required this.onScanPressed,
  });

  final AppTab currentTab;
  final ValueChanged<AppTab> onTabSelected;
  final VoidCallback onScanPressed;

  /// Bar height: 56 item + 2 x 8 padding.
  static double get barHeight => 72.w;

  /// How far the Scan button rises above the bar.
  static double get scanOverhang => 25.5.w;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 388.w,
      height: barHeight + scanOverhang,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          _Glass(
            borderRadius: BorderRadius.circular(80.r),
            child: Container(
              width: 388.w,
              height: barHeight,
              padding: EdgeInsets.all(8.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _item(AppTab.home, AppAssets.navHome, 'Home'),
                  SizedBox(width: 16.w),
                  _item(AppTab.bag, AppAssets.navBag, 'Bag'),
                  SizedBox(width: 116.w),
                  _item(AppTab.favorites, AppAssets.navHeart, 'Favorites'),
                  SizedBox(width: 16.w),
                  _item(AppTab.profile, AppAssets.navUser, 'Profile'),
                ],
              ),
            ),
          ),
          Positioned(top: 0, child: _ScanButton(onPressed: onScanPressed)),
        ],
      ),
    );
  }

  Widget _item(AppTab tab, String icon, String label) {
    final selected = tab == currentTab;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTabSelected(tab),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 56.w,
          height: 56.w,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.card : AppColors.navInactive,
            shape: BoxShape.circle,
          ),
          // Icons render at their native SVG size inside a 24px slot.
          child: SizedBox.square(
            dimension: 24.w,
            child: Center(child: SvgPicture.asset(icon, width: _w(icon))),
          ),
        ),
      ),
    );
  }

  double _w(String icon) => icon == AppAssets.navBag ? 19.8642.w : 24.w;
}

class _ScanButton extends StatelessWidget {
  const _ScanButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Scan',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: _Glass(
          borderRadius: BorderRadius.circular(40.r),
          child: Container(
            width: 80.w,
            height: 80.w,
            alignment: Alignment.center,
            color: AppColors.navInactive,
            child: SvgPicture.asset(
              AppAssets.navScan,
              width: 25.5.w,
              height: 25.5.w,
            ),
          ),
        ),
      ),
    );
  }
}

/// White@40% fill over a 22px backdrop blur, clipped to [borderRadius].
class _Glass extends StatelessWidget {
  const _Glass({required this.borderRadius, required this.child});

  final BorderRadius borderRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: ColoredBox(color: AppColors.glass, child: child),
      ),
    );
  }
}
