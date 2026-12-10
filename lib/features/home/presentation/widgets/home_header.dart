import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_surface.dart';

/// Figma: avatar (70, at 24/60) + "Notification Section": Bell (67, at
/// x 282) overlapped by the basket button (67, at x 337), both at y 61.
///
/// Drawn inside a liquid-glass capsule that grows [GlassAppBar.inset] past
/// that row on every side. Float it with [GlassAppBarOverlay] and leave a
/// [HomeHeader.slot] in the scrolling content so it slides under the glass.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.onProfilePressed,
    required this.onNotificationsPressed,
    required this.onBasketPressed,
  });

  final VoidCallback onProfilePressed;
  final VoidCallback onNotificationsPressed;
  final VoidCallback onBasketPressed;

  /// Height of the Figma header row (the 70px avatar).
  static double get rowHeight => 70.w;

  /// Placeholder for the header row inside the scrolling content.
  static Widget get slot => SizedBox(height: rowHeight);

  @override
  Widget build(BuildContext context) {
    final inset = GlassAppBar.inset;
    return GlassSurface(
      cornerRadius: rowHeight / 2 + inset,
      child: Padding(padding: EdgeInsets.all(inset), child: _row()),
    );
  }

  Widget _row() {
    final button = 67.w;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Tap(
          label: 'Profile',
          onTap: onProfilePressed,
          child: SizedBox.square(
            dimension: 70.w,
            child: Stack(
              children: [
                SvgPicture.asset(AppAssets.avatarRing, width: 70.w),
                ClipOval(
                  child: Image.asset(
                    AppAssets.avatar,
                    width: 70.w,
                    height: 70.w,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Spacer(),
        Padding(
          padding: EdgeInsets.only(top: 1.w),
          // Bell at 0, basket at 55 → 12px overlap, basket on top.
          child: SizedBox(
            width: 122.w,
            height: button,
            child: Stack(
              children: [
                _Tap(
                  label: 'Notifications',
                  onTap: onNotificationsPressed,
                  child: SvgPicture.asset(
                    AppAssets.bellButton,
                    width: button,
                    height: button,
                  ),
                ),
                Positioned(
                  left: 55.w,
                  child: _Tap(
                    label: 'Basket',
                    onTap: onBasketPressed,
                    child: SizedBox.square(
                      dimension: button,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SvgPicture.asset(
                            AppAssets.circleWhite,
                            width: button,
                            height: button,
                          ),
                          SvgPicture.asset(
                            AppAssets.basket,
                            width: 28.w,
                            height: 28.w,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Tap extends StatelessWidget {
  const _Tap({required this.label, required this.onTap, required this.child});

  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: child,
      ),
    );
  }
}
