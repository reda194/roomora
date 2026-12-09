import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';

/// Payment Failed — not in Figma; the Order Successful layout (1:9084)
/// for a declined payment: a red badge, "Payment Failed", why, and two
/// ways forward. Nothing was charged and the order wasn't placed.
class PaymentFailedScreen extends StatelessWidget {
  const PaymentFailedScreen({super.key, required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final router = GoRouter.of(context);
    // Back to the card form to fix the details.
    void tryAgain() => router.pop();
    // Back past the card form to Checkout to pick another method.
    void changeMethod() => router
      ..pop()
      ..pop();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
                child: SizedBox(
                  height: 48.w,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AppBackButton(onPressed: tryAgain),
                      ),
                      Text('Checkout', style: AppTextStyles.appBarTitle),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24.w),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 120.w,
                          height: 120.w,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                          ),
                          child: SvgPicture.asset(
                            AppAssets.close,
                            width: 48.w,
                            height: 48.w,
                            colorFilter: const ColorFilter.mode(
                              AppColors.onPrimary,
                              BlendMode.srcIn,
                            ),
                            semanticsLabel: 'Payment failed',
                          ),
                        ),
                        SizedBox(height: 32.h),
                        Text(
                          'Payment Failed',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.headlineMedium,
                        ),
                        SizedBox(height: 12.h),
                        Text(
                          '$reason No money was taken. Check your card '
                          'details, or pay another way.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, bottomInset + 12.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PrimaryButton(label: 'Try Again', onPressed: tryAgain),
                    SizedBox(height: 16.h),
                    SecondaryButton(
                      label: 'Use Another Method',
                      onPressed: changeMethod,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
