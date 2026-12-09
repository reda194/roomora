import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/confirm_sheet.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../cubit/user_profile_cubit.dart';

/// Figma: Profile (1:9518) — frame 428x926.
///
/// Header (back, "Profile", cart), user summary, "Account settings" and
/// "Other" menus (40px black icon circle, label, chevron; rows 72 apart
/// with 2%-black dividers), and the floating bottom bar with Profile
/// selected. Content scrolls under the bar.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final navBottom = bottomInset + 12.h;

    void back() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
    }

    void todo() {
      // TODO: open the matching screen once it is designed.
    }

    final accountItems = [
      _MenuItem(
        icon: AppAssets.menuUser,
        iconSize: 22,
        label: 'Personal Information',
        iconOffset: const Offset(9, 9),
        onTap: () => context.push(AppRoutes.personalInfo),
      ),
      _MenuItem(
        icon: AppAssets.menuOrder,
        iconSize: 21,
        label: 'Your order',
        iconOffset: const Offset(9, 10),
        mirrorIcon: true, // Figma flips the baggage-cart horizontally
        onTap: () => context.push(AppRoutes.orderHistory),
      ),
      _MenuItem(
        icon: AppAssets.menuWishlist,
        iconSize: 20.0079,
        label: 'Wishlist',
        iconOffset: const Offset(10, 10),
        onTap: () => context.push(AppRoutes.favorites),
      ),
      _MenuItem(
        icon: AppAssets.menuLock,
        iconSize: 21,
        label: 'Password & Security',
        iconOffset: const Offset(9, 10),
        onTap: () => context.push(AppRoutes.passwordSecurity),
      ),
      _MenuItem(
        icon: AppAssets.menuBell,
        iconSize: 22.0079,
        label: 'Notifications Preferences',
        iconOffset: const Offset(9, 9),
        onTap: () => context.push(AppRoutes.notificationPrefs),
      ),
    ];
    final otherItems = [
      _MenuItem(
        icon: AppAssets.menuChat,
        iconSize: 22,
        label: 'Terms & Conditions',
        iconOffset: const Offset(9, 9),
        onTap: () => context.push(AppRoutes.terms),
      ),
      _MenuItem(
        icon: AppAssets.menuInfo,
        iconSize: 23,
        label: 'Help Center',
        iconOffset: const Offset(8, 9),
        onTap: () => context.push(AppRoutes.helpSupport),
      ),
      _MenuItem(
        icon: AppAssets.menuSettings,
        iconSize: 22.0079,
        label: 'Settings',
        iconOffset: const Offset(8.5, 9),
        // No Settings screen in Figma yet; Language (1:9905) is the
        // settings page that exists.
        onTap: () => context.push(AppRoutes.language),
      ),
      _MenuItem(
        icon: AppAssets.menuSignOut,
        iconSize: 22,
        label: 'Sign out',
        iconOffset: const Offset(9, 9),
        onTap: () async {
          final ok = await showConfirmSheet(
            context,
            title: 'Sign out?',
            message:
                "You'll need to sign in again to see your orders and "
                'favorites.',
            confirmLabel: 'Sign Out',
          );
          if (!ok || !context.mounted) return;
          context.read<AuthCubit>().signOut();
          context.go(AppRoutes.signIn);
        },
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          // Fill the screen so the floating bar stays at the bottom even
          // when the content is shorter than the viewport.
          fit: StackFit.expand,
          children: [
            SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  24.w,
                  16.h,
                  24.w,
                  navBottom + AppBottomNavBar.barHeight + 16.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(
                      onBack: back,
                      onCart: () => context.push(AppRoutes.cart),
                    ),
                    SizedBox(height: 24.h), // header end 111 → profile 135
                    const _UserSummary(),
                    SizedBox(height: 24.h), // profile end 195 → section 219
                    TopAlignedBox(
                      minHeight: 38.h, // "Account settings" 219 → row 257
                      child: Text(
                        'Account settings',
                        style: AppTextStyles.fieldLabel,
                      ),
                    ),
                    _MenuSection(items: accountItems),
                    SizedBox(height: 16.h), // last row end 585 → "Other" 601
                    TopAlignedBox(
                      minHeight: 50.h, // "Other" 601 → row 651
                      child: Text('Other', style: AppTextStyles.fieldLabel),
                    ),
                    _MenuSection(items: otherItems),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: navBottom,
              child: Center(
                child: AppBottomNavBar(
                  currentTab: AppTab.profile,
                  onTabSelected: (tab) {
                    switch (tab) {
                      case AppTab.home:
                        context.go(AppRoutes.home);
                      case AppTab.bag:
                        context.push(AppRoutes.orderHistory);
                      case AppTab.favorites:
                        context.push(AppRoutes.favorites);
                      case AppTab.profile:
                        break; // already here
                    }
                  },
                  onScanPressed: todo,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack, required this.onCart});

  final VoidCallback onBack;
  final VoidCallback onCart;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48.w,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: AppBackButton(onPressed: onBack),
          ),
          Text('Profile', style: AppTextStyles.appBarTitle),
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              button: true,
              label: 'Cart',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onCart,
                child: SizedBox.square(
                  dimension: 48.w,
                  child: Stack(
                    children: [
                      SvgPicture.asset(
                        AppAssets.iconButtonBg,
                        width: 48.w,
                        height: 48.w,
                      ),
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
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 60px avatar, 12 gap, name (Medium 16 / 1.4) over email (Regular 14 /
/// 1.55, 40%), 4 apart.
class _UserSummary extends StatelessWidget {
  const _UserSummary();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipOval(
          child: Image.asset(
            AppAssets.profileAvatar,
            width: 60.w,
            height: 60.w,
            fit: BoxFit.cover,
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: BlocBuilder<UserProfileCubit, UserProfile>(
            builder: (context, user) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  user.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.fieldLabel,
                ),
                SizedBox(height: 4.h),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.listItem.copyWith(
                    color: AppColors.textSecondary,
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

class _MenuItem {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.iconSize,
    required this.iconOffset,
    required this.onTap,
    this.mirrorIcon = false,
  });

  final String icon;
  final String label;

  /// Native (square) size of the glyph SVG in Figma px.
  final double iconSize;

  /// Figma inset of the glyph inside the 40px circle (left, top).
  final Offset iconOffset;
  final bool mirrorIcon;
  final VoidCallback onTap;
}

/// Rows 40 tall; divider 16 below each row (except the last), next row 15
/// below the divider → 72 row pitch.
class _MenuSection extends StatelessWidget {
  const _MenuSection({required this.items});

  final List<_MenuItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) ...[
            SizedBox(height: 16.h),
            SvgPicture.asset(
              AppAssets.dividerSubtle,
              width: double.infinity,
              height: 1,
              fit: BoxFit.fill,
            ),
            SizedBox(height: 15.h),
          ],
          _MenuRow(item: items[i]),
        ],
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.item});

  final _MenuItem item;

  @override
  Widget build(BuildContext context) {
    Widget glyph = SvgPicture.asset(
      item.icon,
      width: item.iconSize.w,
      height: item.iconSize.w,
    );
    if (item.mirrorIcon) {
      glyph = Transform.flip(flipX: true, child: glyph);
    }
    return Semantics(
      button: true,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: item.onTap,
        child: SizedBox(
          height: 40.w,
          child: Row(
            children: [
              Container(
                width: 40.w,
                height: 40.w,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Stack(
                  children: [
                    Positioned(
                      left: item.iconOffset.dx.w,
                      top: item.iconOffset.dy.w,
                      child: glyph,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.listItem,
                ),
              ),
              SvgPicture.asset(
                AppAssets.chevronRight,
                width: 24.w,
                height: 24.w,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
