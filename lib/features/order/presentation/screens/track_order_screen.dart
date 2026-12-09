import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../home/presentation/widgets/framed_image.dart';
import '../courier_contact.dart';
import '../cubit/orders_cubit.dart';
import '../models/order_tracking.dart';

/// Figma: Track Order (1:10538) — 428x926.
///
/// Full-bleed map behind the "Order Tracking" header; a white sheet from
/// y 362 (radius 24, grab bar at 378) holds the courier row (y 400), the
/// "Progress of your Order" timeline (y 505) and an outlined "Back to home"
/// pinned 12 above the home indicator (y 824).
class TrackOrderScreen extends StatefulWidget {
  const TrackOrderScreen({super.key, required this.order});

  /// The order being tracked (from History's "Track Now"); its latest
  /// state is read from [OrdersCubit].
  final PlacedOrder order;

  static double get sheetTop => 362.h;

  @override
  State<TrackOrderScreen> createState() => _TrackOrderScreenState();
}

class _TrackOrderScreenState extends State<TrackOrderScreen> {
  /// Re-reads the clock so stages advance while the screen is open.
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersCubit>();
    final order = orders.byId(widget.order.id) ?? widget.order;
    final tracking = OrderTracking.forOrder(order, now: orders.clock());
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Figma crop of the map photo inside the 428x926 frame.
            Positioned(
              left: -98.01.w,
              top: -1.3.w,
              width: 623.42.w,
              height: 473.37.w,
              child: Image.asset(
                AppAssets.trackingMap,
                fit: BoxFit.fill,
                excludeFromSemantics: true,
              ),
            ),
            // Positioned, so StackFit.expand doesn't stretch the header
            // row to full height.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
                  child: _Header(onBack: () => _back(context)),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: TrackOrderScreen.sheetTop,
              bottom: 0,
              child: _Sheet(
                tracking: tracking,
                bottomInset: bottomInset,
                onBackToHome: () => context.go(AppRoutes.home),
                onChat: () => context.push(AppRoutes.courierChat, extra: order),
                onCall: () => CourierContact.call(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.orderHistory);
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  final VoidCallback onBack;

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
          Text('Order Tracking', style: AppTextStyles.appBarTitle),
        ],
      ),
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({
    required this.tracking,
    required this.bottomInset,
    required this.onBackToHome,
    required this.onChat,
    required this.onCall,
  });

  final VoidCallback onChat;
  final VoidCallback onCall;

  final OrderTracking tracking;
  final double bottomInset;
  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: Column(
        children: [
          SizedBox(height: 16.h), // sheet 362 → bar 378
          Container(
            width: 60.w,
            height: 6.h,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(10.r),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 24.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CourierRow(
                    tracking: tracking,
                    onChat: onChat,
                    onCall: onCall,
                  ),
                  SizedBox(height: 16.37.h), // courier end 488.6 → 505
                  Text(
                    'Progress of your Order',
                    style: AppTextStyles.trackingTitle,
                  ),
                  SizedBox(height: 18.59.h),
                  _Timeline(steps: tracking.steps),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, bottomInset + 12.h),
            child: SecondaryButton(
              label: 'Back to home',
              onPressed: onBackToHome,
            ),
          ),
        ],
      ),
    );
  }
}

/// Figma "Shipment": 53px photo, name + role, then chat / call buttons.
class _CourierRow extends StatelessWidget {
  const _CourierRow({
    required this.tracking,
    required this.onChat,
    required this.onCall,
  });

  final OrderTracking tracking;
  final VoidCallback onChat;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 17.73.h),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13.29.r),
            child: SizedBox.square(
              dimension: 53.18.w,
              child: FramedImage(
                asset: tracking.courierPhoto,
                frame: const Rect.fromLTWH(0, -0.0807, 1, 1.4998),
              ),
            ),
          ),
          SizedBox(width: 13.29.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tracking.courierName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.tag,
                ),
                SizedBox(height: 8.h),
                Text(tracking.courierRole, style: AppTextStyles.courierRole),
              ],
            ),
          ),
          _ContactButton(
            icon: AppAssets.trackChat,
            iconSize: 24.37.w,
            // The chat glyph sits ~0.5px up-left of centre in Figma.
            nudge: Offset(-0.51.w, -0.51.w),
            label: 'Message ${tracking.courierName}',
            onTap: onChat,
          ),
          SizedBox(width: 8.86.w),
          _ContactButton(
            icon: AppAssets.trackPhone,
            iconSize: 22.16.w,
            label: 'Call ${tracking.courierName}',
            onTap: onCall,
          ),
        ],
      ),
    );
  }
}

/// 44px black circle with a thin white ring and a white glyph.
class _ContactButton extends StatelessWidget {
  const _ContactButton({
    required this.icon,
    required this.iconSize,
    required this.label,
    required this.onTap,
    this.nudge = Offset.zero,
  });

  final String icon;
  final double iconSize;
  final Offset nudge;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 44.32.w,
          height: 44.32.w,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.onPrimary, width: 1.11.w),
          ),
          child: Transform.translate(
            offset: nudge,
            child: SvgPicture.asset(icon, width: iconSize, height: iconSize),
          ),
        ),
      ),
    );
  }
}

/// Figma "tracking": rows every 84.83 (46.48 circles), joined by 27.89
/// connectors — black up to the latest reached step, #ECE8E5 beyond.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.steps});

  final List<TrackingStep> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Padding(
              // Row end 46.48 → line 52.29..80.18 → next row 84.83.
              padding: EdgeInsets.fromLTRB(20.92.w, 5.81.w, 0, 4.65.w),
              child: RotatedBox(
                quarterTurns: 1,
                child: SvgPicture.asset(
                  steps[i].reached
                      ? AppAssets.trackLineDone
                      : AppAssets.trackLineTodo,
                  width: 27.89.w,
                  height: 1.74.w,
                ),
              ),
            ),
          _StepRow(step: steps[i]),
        ],
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step});

  final TrackingStep step;

  /// Figma glyph sizes, and their offset from the circle's centre (some
  /// sit slightly off-centre in their 23px box).
  static const _glyphs = <String, (Size, Offset)>{
    AppAssets.trackStore: (Size(19.17, 19.17), Offset.zero),
    AppAssets.trackBike: (Size(21.11, 18.5), Offset(0, -0.24)),
    AppAssets.trackPin: (Size(17.24, 19.64), Offset(0, 0.81)),
  };

  @override
  Widget build(BuildContext context) {
    final (size, nudge) =
        _glyphs[step.icon] ?? (const Size(23.24, 23.24), Offset.zero);
    return Semantics(
      label:
          '${step.title}, ${step.label}, ${step.time}'
          '${step.reached ? '' : ', upcoming'}',
      excludeSemantics: true,
      child: Row(
        children: [
          Container(
            width: 46.48.w,
            height: 46.48.w,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: step.reached ? AppColors.primary : AppColors.stepPending,
              shape: BoxShape.circle,
            ),
            child: Transform.translate(
              offset: Offset(nudge.dx.w, nudge.dy.w),
              child: SvgPicture.asset(
                step.icon,
                width: size.width.w,
                height: size.height.w,
                colorFilter: ColorFilter.mode(
                  step.reached ? AppColors.onPrimary : AppColors.primary,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
          SizedBox(width: 18.59.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.stepTitle,
                ),
                SizedBox(height: 4.65.w),
                Row(
                  children: [
                    Text(step.label, style: AppTextStyles.caption),
                    SizedBox(width: 9.3.w),
                    SvgPicture.asset(
                      AppAssets.trackDot,
                      width: 5.81.w,
                      height: 5.81.w,
                    ),
                    SizedBox(width: 9.3.w),
                    Text(step.time, style: AppTextStyles.caption),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
