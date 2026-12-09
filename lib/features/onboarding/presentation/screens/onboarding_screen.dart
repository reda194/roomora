import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/primary_button.dart';
import '../models/onboarding_content.dart';
import '../widgets/device_mockup.dart';
import '../widgets/page_indicator.dart';

/// Figma: 04_Onboarding (1:11057), 02_Onboarding (1:11130),
/// 03_Onboarding (1:11094) — frame 428x926.
///
/// Device mockup, white sheet and copy swipe together inside the [PageView];
/// the indicator, primary button and "Skip" are fixed on top.
/// Vertical positions are Figma `top` values scaled with `.h`.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pageDuration = Duration(milliseconds: 350);
  static const _pageCurve = Curves.easeInOut;

  final PageController _controller = PageController();
  int _currentIndex = 0;

  bool get _isLastPage => _currentIndex == onboardingPages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPrimaryPressed() {
    if (_isLastPage) {
      _finish();
    } else {
      _controller.nextPage(duration: _pageDuration, curve: _pageCurve);
    }
  }

  void _onSkipPressed() {
    _controller.animateToPage(
      onboardingPages.length - 1,
      duration: _pageDuration,
      curve: _pageCurve,
    );
  }

  void _finish() => context.go(AppRoutes.createAccount);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: onboardingPages.length,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemBuilder: (context, index) =>
                  _OnboardingPage(content: onboardingPages[index]),
            ),
            // Dot: top 743, centered.
            Positioned(
              top: 743.h,
              left: 0,
              right: 0,
              child: Center(
                child: PageIndicator(
                  count: onboardingPages.length,
                  currentIndex: _currentIndex,
                ),
              ),
            ),
            // Button Container: top 773, left 24, 380 x 56.
            Positioned(
              top: 773.h,
              left: 24.w,
              right: 24.w,
              child: PrimaryButton(
                label: _isLastPage ? 'Get Started' : 'Next',
                onPressed: _onPrimaryPressed,
              ),
            ),
            // Skip: text box top 843, 25 tall. Padding enlarges the tap
            // target without moving the text. Hidden on the last page.
            Positioned(
              top: 833.h,
              left: 0,
              right: 0,
              child: Center(
                child: IgnorePointer(
                  ignoring: _isLastPage,
                  child: AnimatedOpacity(
                    opacity: _isLastPage ? 0 : 1,
                    duration: _pageDuration,
                    child: GestureDetector(
                      onTap: _onSkipPressed,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 24.w,
                          vertical: 10.h,
                        ),
                        child: Semantics(
                          button: true,
                          child: Text('Skip', style: AppTextStyles.bodyLarge),
                        ),
                      ),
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

/// One swipeable page: device mockup, curved white sheet, title + description.
class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.content});

  final OnboardingContent content;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Device: 270.415 x 555, center at (214.5, 349.5) → top 72.
        Positioned(
          top: 72.h,
          left: 0,
          right: 0,
          child: Center(
            child: DeviceMockup(
              screenImage: content.screenImage,
              width: 270.415.w,
            ),
          ),
        ),
        // Rectangle 16: white sheet with curved top, top 520 → bottom edge.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 406.h,
          child: SvgPicture.asset(AppAssets.onboardingSheet, fit: BoxFit.fill),
        ),
        // Text: top 559, left 20, width 388, gap 8.
        Positioned(
          top: 559.h,
          left: 20.w,
          right: 20.w,
          child: Column(
            children: [
              Text(
                content.title,
                textAlign: TextAlign.center,
                style: AppTextStyles.headlineLarge,
              ),
              SizedBox(height: 8.h),
              Text(
                content.description,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyLarge,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
