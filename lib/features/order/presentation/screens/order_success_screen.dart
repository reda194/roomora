import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../checkout/presentation/models/checkout_order.dart';
import '../cubit/orders_cubit.dart';

/// Figma: Order Successful (Payment, 1:9084) — frame 428x926.
///
/// Reached with `context.go` from Payment, so the flow can't be re-entered
/// with back; the header back arrow and "Back to home" both return Home.
/// Illustration positions are Figma coordinates measured from the header
/// bottom (y 111): confetti 304, badge centre 452, title 557, subtitle 601.
class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({super.key, this.order, this.placed});

  /// What was ordered; `null` when opened directly.
  final CheckoutOrder? order;

  /// The recorded order, for "View Order" (its details; History if unset).
  final PlacedOrder? placed;

  static const double _headerBottom = 111;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    void goHome() => context.go(AppRoutes.home);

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
                        child: AppBackButton(onPressed: goHome),
                      ),
                      Text('Checkout', style: AppTextStyles.appBarTitle),
                    ],
                  ),
                ),
              ),
              const Expanded(child: _SuccessIllustration()),
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, bottomInset + 12.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PrimaryButton(
                      label: 'View Order',
                      // Checkout flow already replaced: details' back goes to
                      // History, whose back goes Home.
                      onPressed: () => placed == null
                          ? context.go(AppRoutes.orderHistory)
                          : context.go(AppRoutes.orderDetails, extra: placed),
                    ),
                    SizedBox(height: 16.h), // 752+56 → 824
                    SecondaryButton(label: 'Back to home', onPressed: goHome),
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

/// Confetti (307x296 at x 60.4), the 108.6px check badge centred on the
/// confetti, then "Order Successful!" and the subtitle, all centred.
class _SuccessIllustration extends StatelessWidget {
  const _SuccessIllustration();

  double _y(double figmaY) => (figmaY - OrderSuccessScreen._headerBottom).h;

  @override
  Widget build(BuildContext context) {
    const badge = 108.579;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: _y(304),
          left: 0,
          right: 0,
          child: Center(
            child: SvgPicture.asset(
              AppAssets.confetti,
              width: 307.164.w,
              height: 296.449.w,
              excludeFromSemantics: true,
            ),
          ),
        ),
        Positioned(
          top: _y(452.22 - badge / 2),
          left: 0,
          right: 0,
          child: Center(
            child: SvgPicture.asset(
              AppAssets.successBadge,
              width: badge.w,
              height: badge.w,
              semanticsLabel: 'Order confirmed',
            ),
          ),
        ),
        Positioned(
          top: _y(557),
          left: 48.w,
          right: 48.w,
          child: Text(
            'Order Successful!',
            textAlign: TextAlign.center,
            style: AppTextStyles.headlineMedium,
          ),
        ),
        Positioned(
          top: _y(600.71),
          left: 48.w,
          right: 48.w,
          child: Text(
            'You have successfully made order',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary,
          ),
        ),
      ],
    );
  }
}
