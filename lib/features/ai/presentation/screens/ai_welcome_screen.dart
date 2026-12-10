import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../scan.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/routing/tab_navigation.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../home/presentation/widgets/home_header.dart';
import '../widgets/ai_widgets.dart';

/// Figma: AI Roomora (1:7730) — 428x926.
///
/// Home's header (avatar, bell, basket), the 237px burst at y 238, "Buy
/// Furniture Smarter with AI" (y 515) with its intro, a 198px "Get
/// Started" at y 637, and the bottom bar on the Home tab — this is Home's
/// AI mode, opened from the AI category chip.
class AiWelcomeScreen extends StatelessWidget {
  const AiWelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final navBottom = bottomInset + 12.h;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            GlassAppBarOverlay(
              top: 13.h, // avatar at y 60
              appBar: HomeHeader(
                onProfilePressed: () => context.push(AppRoutes.profile),
                onNotificationsPressed: () =>
                    context.push(AppRoutes.notifications),
                onBasketPressed: () => context.push(AppRoutes.cart),
              ),
              child: SafeArea(
                bottom: false,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    24.w,
                    13.h, // avatar at y 60
                    24.w,
                    navBottom + AppBottomNavBar.barHeight + 16.h,
                  ),
                  child: Column(
                    children: [
                      HomeHeader.slot,
                      // Header end 130 → burst 238.
                      SizedBox(height: 108.h),
                      Transform.translate(
                        // Figma centres the burst 3.5px left of the frame.
                        offset: Offset(-3.5.w, 0),
                        child: AiBurst(size: 237.w),
                      ),
                      SizedBox(height: 40.h), // burst end 475 → title 515
                      TopAlignedBox(
                        minHeight: 122.h, // title 515 → button 637
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: 364.w,
                          child: Column(
                            children: [
                              Text(
                                'Buy Furniture Smarter with AI',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.aiTitle,
                              ),
                              SizedBox(height: 8.h),
                              Text(
                                // Figma: "need I’ll" (missing comma).
                                'Tell me your style or need, I’ll find the '
                                'best deals and products just for you.',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.aiSubtitle,
                              ),
                            ],
                          ),
                        ),
                      ),
                      PrimaryButton(
                        label: 'Get Started',
                        width: 198.w,
                        onPressed: () => context.push(AppRoutes.aiChat),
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
                  onTabSelected: (tab) => tab == AppTab.home
                      ? context.go(AppRoutes.home)
                      : openTab(context, tab, current: AppTab.home),
                  onScanPressed: () => Scan.start(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
