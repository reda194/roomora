import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/backend/auth_service.dart';
import '../../../../core/backend/live_backend.dart';
import '../../../../core/widgets/app_message.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/social_button.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../cubit/auth_cubit.dart';
import '../widgets/auth_switch_link.dart';
import '../widgets/or_divider.dart';

/// Figma: Create Account (1:10634) and its Typing / Filled states
/// (1:10691, 1:10832, 1:10889) — frame 428x926.
///
/// Laid out as a scrollable column below the safe area (Figma's 47px status
/// bar) so it adapts to real notch heights and the keyboard. Gaps are the
/// distances between Figma layers. The primary button is disabled until all
/// three fields have text, matching the empty vs. filled Figma states.
class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _username = TextEditingController();
  final _emailOrPhone = TextEditingController();
  final _password = TextEditingController();

  late final Listenable _form = Listenable.merge([
    _username,
    _emailOrPhone,
    _password,
  ]);

  bool get _isComplete =>
      _username.text.trim().isNotEmpty &&
      _emailOrPhone.text.trim().isNotEmpty &&
      _password.text.isNotEmpty;

  @override
  void dispose() {
    _username.dispose();
    _emailOrPhone.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (!_isComplete || _busy) return;
    FocusScope.of(context).unfocus();
    final live = LiveBackend.maybeOf(context);
    if (live != null) return _signUpLive(live);
    // TODO: call the sign-up API before moving on.
    context.push(AppRoutes.verification, extra: _emailOrPhone.text.trim());
  }

  Future<void> _signUpLive(LiveBackend live) async {
    final email = _emailOrPhone.text.trim();
    final String? problem;
    if (!AuthService.isValidEmail(email)) {
      problem = 'Enter a valid email address (phone sign-up isn’t available).';
    } else if (!AuthCubit.isValidPassword(_password.text)) {
      problem = 'Use at least ${AuthCubit.minPasswordLength} characters.';
    } else {
      problem = null;
    }
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final outcome = await live.auth.signUp(
        email: email,
        password: _password.text,
        fullName: _username.text,
      );
      if (!mounted) return;
      switch (outcome) {
        case SignUpOutcome.signedIn:
          context.go(AppRoutes.home);
        case SignUpOutcome.codeSent:
          context.push(AppRoutes.verification, extra: email);
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _signUpWithGoogle() {
    if (LiveBackend.maybeOf(context) != null) {
      showNotAvailableYet(context, 'Google sign-up');
    }
    // TODO: integrate Google Sign-In.
  }

  void _signUpWithFacebook() {
    if (LiveBackend.maybeOf(context) != null) {
      showNotAvailableYet(context, 'Facebook sign-up');
    }
    // TODO: integrate Facebook Login.
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 24.h),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title & Subtitle: top 71 (24 below status bar), gap 4.
                  // The first label starts 82 below the title's top.
                  TopAlignedBox(
                    minHeight: 82.h,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Create Account', style: AppTextStyles.titleLarge),
                        SizedBox(height: 4.h),
                        Text(
                          'Start learning with create your account',
                          style: AppTextStyles.subtitle,
                        ),
                      ],
                    ),
                  ),
                  LabeledField(
                    label: 'Username',
                    field: AppTextField(
                      controller: _username,
                      hintText: 'Create your username',
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newUsername],
                    ),
                  ),
                  SizedBox(height: 16.h),
                  LabeledField(
                    label: 'Email or Phone Number',
                    field: AppTextField(
                      controller: _emailOrPhone,
                      hintText: 'Enter your email or phone number',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [
                        AutofillHints.email,
                        AutofillHints.telephoneNumber,
                      ],
                    ),
                  ),
                  SizedBox(height: 16.h),
                  LabeledField(
                    label: 'Password',
                    field: AppTextField(
                      controller: _password,
                      hintText: 'Create your password',
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      onSubmitted: (_) => _submit(),
                    ),
                  ),
                  if (_error case final e?)
                    Padding(
                      padding: EdgeInsets.only(top: 12.h),
                      child: Text(
                        e,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  SizedBox(height: 36.h),
                  ListenableBuilder(
                    listenable: _form,
                    builder: (context, _) => PrimaryButton(
                      label: 'Create Account',
                      onPressed: _isComplete && !_busy ? _submit : null,
                    ),
                  ),
                  SizedBox(height: 36.h),
                  const OrDivider(),
                  SizedBox(height: 35.6.h),
                  SocialButton(
                    iconAsset: AppAssets.google,
                    label: 'Sign Up with Google',
                    onPressed: _signUpWithGoogle,
                  ),
                  SizedBox(height: 15.h),
                  SocialButton(
                    iconAsset: AppAssets.facebook,
                    label: 'Sign Up with Facebook',
                    onPressed: _signUpWithFacebook,
                  ),
                  SizedBox(height: 24.h),
                  AuthSwitchLink(
                    question: 'Already have an account?',
                    action: 'Sign In',
                    onTap: () => context.go(AppRoutes.signIn),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
