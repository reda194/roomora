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
import '../../../../core/utils/date_time_format.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../courier_contact.dart';
import '../cubit/courier_chat_cubit.dart';
import '../cubit/orders_cubit.dart';
import '../models/order_tracking.dart';

/// Chat with the courier — not in Figma; built from the app's patterns:
/// the standard header (with Track Order's black call button on the
/// right), bubbles (yours black, the courier's white, radius 20), and a
/// pill text field + black send button pinned above the keyboard.
class CourierChatScreen extends StatefulWidget {
  const CourierChatScreen({super.key, required this.order});

  final PlacedOrder order;

  /// How long the scripted courier takes to answer.
  static const Duration replyDelay = Duration(seconds: 2);

  @override
  State<CourierChatScreen> createState() => _CourierChatScreenState();
}

class _CourierChatScreenState extends State<CourierChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  Timer? _reply;

  String get _orderId => widget.order.id;
  CourierChatCubit get _chat => context.read<CourierChatCubit>();
  DateTime _now() => context.read<OrdersCubit>().clock();

  @override
  void initState() {
    super.initState();
    _chat.start(
      _orderId,
      courierName: OrderTracking.demoCourierName,
      at: widget.order.placedAt,
    );
  }

  @override
  void dispose() {
    _reply?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _chat.send(_orderId, text, at: _now());
    _input.clear();
    _scrollToEnd();
    _reply?.cancel();
    _reply = Timer(CourierChatScreen.replyDelay, () {
      if (!mounted) return;
      _chat.receive(_orderId, CourierChatCubit.autoReply, at: _now());
      _scrollToEnd();
    });
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.orderHistory);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 16.h),
                child: _Header(onBack: _back),
              ),
              Expanded(
                child:
                    BlocBuilder<
                      CourierChatCubit,
                      Map<String, List<ChatMessage>>
                    >(
                      builder: (context, _) {
                        final messages = _chat.thread(_orderId);
                        return ListView.separated(
                          controller: _scroll,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 16.h),
                          itemCount: messages.length,
                          separatorBuilder: (_, __) => SizedBox(height: 12.h),
                          itemBuilder: (_, i) => _Bubble(message: messages[i]),
                        );
                      },
                    ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  24.w,
                  8.h,
                  24.w,
                  (keyboard > 0 ? keyboard : bottomInset) + 12.h,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _input,
                        hintText: 'Message ${OrderTracking.demoCourierName}',
                        textInputAction: TextInputAction.send,
                        textCapitalization: TextCapitalization.sentences,
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    _RoundButton(
                      label: 'Send message',
                      onTap: _send,
                      child: SvgPicture.asset(
                        AppAssets.chevronRight,
                        width: 20.w,
                        height: 20.w,
                        colorFilter: const ColorFilter.mode(
                          AppColors.onPrimary,
                          BlendMode.srcIn,
                        ),
                      ),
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
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                OrderTracking.demoCourierName,
                style: AppTextStyles.appBarTitle,
              ),
              Text('Courier', style: AppTextStyles.courierRole),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: _RoundButton(
              label: 'Call ${OrderTracking.demoCourierName}',
              onTap: () => CourierContact.call(context),
              child: SvgPicture.asset(
                AppAssets.trackPhone,
                width: 22.16.w,
                height: 22.16.w,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Track Order's 44px black contact circle.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.label,
    required this.onTap,
    required this.child,
  });

  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 44.32.w,
          height: 44.32.w,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final mine = !message.fromCourier;
    final r = Radius.circular(20.r);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 280.w),
        child: Column(
          crossAxisAlignment: mine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: mine ? AppColors.primary : AppColors.card,
                borderRadius: BorderRadius.only(
                  topLeft: r,
                  topRight: r,
                  bottomLeft: mine ? r : Radius.circular(4.r),
                  bottomRight: mine ? Radius.circular(4.r) : r,
                ),
              ),
              child: Text(
                message.text,
                style: AppTextStyles.bodySmall.copyWith(
                  color: mine ? AppColors.onPrimary : AppColors.primary,
                ),
              ),
            ),
            SizedBox(height: 4.h),
            Text(formatClock(message.at), style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}
