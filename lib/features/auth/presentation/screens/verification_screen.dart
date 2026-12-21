import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/backend/auth_service.dart';
import '../../../../core/backend/live_backend.dart';
import '../../../../core/widgets/app_message.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../cubit/auth_cubit.dart';
import '../widgets/otp_input.dart';

/// Figma: Verification — Typing (1:10946) and Filled (1:10999), 428x926.
///
/// Scrollable column below the safe area; gaps are Figma layer distances.
/// "Submit" is disabled until all [codeLength] digits are entered; completing
/// the code dismisses the keyboard, matching the Filled state.
/// Why a code is being verified.
enum VerificationPurpose { signUp, resetPassword }

/// Route `extra` for the Verification screen.
class VerificationArgs {
  const VerificationArgs({
    required this.destination,
    this.purpose = VerificationPurpose.signUp,
  });

  final String destination;
  final VerificationPurpose purpose;
}

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({
    super.key,
    required this.destination,
    this.purpose = VerificationPurpose.signUp,
  });

  /// Email or phone number the code was sent to.
  final String destination;

  /// Sign-up finishes by signing in; a password reset continues to the
  /// New Password screen.
  final VerificationPurpose purpose;

  /// Demo code length (Figma). Live builds use the project's OTP length.
  static const int codeLength = 5;

  static int codeLengthOf(BuildContext context) =>
      LiveBackend.maybeOf(context)?.config.otpLength ?? codeLength;

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final _code = TextEditingController();
  final _codeFocus = FocusNode();

  bool _busy = false;
  String? _error;

  late final int _length = VerificationScreen.codeLengthOf(context);

  bool get _isComplete => _code.text.length == _length;

  @override
  void dispose() {
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(
        widget.purpose == VerificationPurpose.signUp
            ? AppRoutes.createAccount
            : AppRoutes.signIn,
      );
    }
  }

  Future<void> _submit() async {
    if (!_isComplete || _busy) return;
    _codeFocus.unfocus();
    final live = LiveBackend.maybeOf(context);
    if (live != null) return _verifyLive(live);
    // TODO: verify the code with the API before continuing.
    switch (widget.purpose) {
      case VerificationPurpose.signUp:
        context.read<AuthCubit>().signedUp(widget.destination);
        context.go(AppRoutes.home);
      case VerificationPurpose.resetPassword:
        context.pushReplacement(
          AppRoutes.resetPassword,
          extra: widget.destination,
        );
    }
  }

  /// Checks the emailed code with Supabase Auth.
  Future<void> _verifyLive(LiveBackend live) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      switch (widget.purpose) {
        case VerificationPurpose.signUp:
          await live.auth.verifySignUpCode(widget.destination, _code.text);
          if (mounted) context.go(AppRoutes.home);
        case VerificationPurpose.resetPassword:
          await live.auth.verifyRecoveryCode(widget.destination, _code.text);
          if (mounted) {
            context.pushReplacement(
              AppRoutes.resetPassword,
              extra: widget.destination,
            );
          }
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    _code.clear();
    _codeFocus.requestFocus();
    final live = LiveBackend.maybeOf(context);
    if (live == null) return;
    try {
      await switch (widget.purpose) {
        VerificationPurpose.signUp => live.auth.resendSignUpCode(
          widget.destination,
        ),
        VerificationPurpose.resetPassword => live.auth.sendPasswordResetCode(
          widget.destination,
        ),
      };
      if (mounted) showAppMessage(context, 'We sent you a new code.');
    } on AuthFailure catch (e) {
      if (mounted) showAppMessage(context, e.message);
    }
    // TODO: call the resend-code API.
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(title: 'Verification', onBack: _back),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              24.w,
              MediaQuery.paddingOf(context).top + 16.h,
              24.w,
              24.h,
            ),
            child: Column(
              children: [
                // Header Container: back button top 63 (16 below status bar).
                GlassAppBar.slot,
                // Illustration: top 187 (76 below the header).
                SizedBox(height: 76.h),
                const _Illustration(),
                // Title & Subtitle: top 415; Input Code: top 536 (121 apart).
                SizedBox(height: 50.h),
                TopAlignedBox(
                  minHeight: 121.h,
                  alignment: Alignment.topCenter,
                  child: _Heading(destination: widget.destination),
                ),
                OtpInput(
                  controller: _code,
                  focusNode: _codeFocus,
                  length: _length,
                  autofocus: true,
                  onCompleted: (_) => _codeFocus.unfocus(),
                ),
                if (_error case final e?)
                  Padding(
                    padding: EdgeInsets.only(top: 12.h),
                    child: Text(
                      e,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ),
                // Button Container: top 642 (36 below the code row).
                SizedBox(height: 36.h),
                ListenableBuilder(
                  listenable: _code,
                  builder: (context, _) => PrimaryButton(
                    label: 'Submit',
                    onPressed: _isComplete && !_busy ? _submit : null,
                  ),
                ),
                // Resend line: top 714 (16 below the button).
                SizedBox(height: 16.h),
                _ResendPrompt(onResend: _resend),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma "Illustration": 178 ring (black@10%) around a 123.231 black circle
/// with the 43.815 sms/lock icon (inset 32.22%).
class _Illustration extends StatelessWidget {
  const _Illustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 178.w,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SvgPicture.asset(
            AppAssets.verificationRingOuter,
            width: 178.w,
            height: 178.w,
          ),
          SvgPicture.asset(
            AppAssets.verificationRingInner,
            width: 123.231.w,
            height: 123.231.w,
          ),
          SvgPicture.asset(
            AppAssets.smsLock,
            width: 43.8154.w,
            height: 43.8154.w,
          ),
        ],
      ),
    );
  }
}

/// "Verification Code" + "We have to sent the code verification to" + [destination].
class _Heading extends StatelessWidget {
  const _Heading({required this.destination});

  final String destination;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Verification Code',
          textAlign: TextAlign.center,
          style: AppTextStyles.headlineMedium,
        ),
        SizedBox(height: 10.h),
        Text.rich(
          TextSpan(
            text: 'We have to sent the code verification to',
            children: [
              if (destination.isNotEmpty)
                TextSpan(
                  text: '\n$destination',
                  style: const TextStyle(color: AppColors.primary),
                ),
            ],
          ),
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySecondary,
        ),
      ],
    );
  }
}

/// "Didn’t recive the code? **Resend**" — only "Resend" is tappable.
class _ResendPrompt extends StatelessWidget {
  const _ResendPrompt({required this.onResend});

  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Didn’t recive the code? ', style: AppTextStyles.bodySecondary),
        Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onResend,
            child: Text('Resend', style: AppTextStyles.link),
          ),
        ),
      ],
    );
  }
}
