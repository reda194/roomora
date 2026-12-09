import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/social_button.dart';
import '../../../../core/widgets/top_aligned_box.dart';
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

  void _submit() {
    if (!_isComplete) return;
    FocusScope.of(context).unfocus();
    // TODO: call the sign-up API before moving on.
    context.push(AppRoutes.verification, extra: _emailOrPhone.text.trim());
  }

  void _signUpWithGoogle() {
    // TODO: integrate Google Sign-In.
  }

  void _signUpWithFacebook() {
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
                  _LabeledField(
                    label: 'Username',
                    field: AppTextField(
                      controller: _username,
                      hintText: 'Create your username',
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newUsername],
                    ),
                  ),
                  SizedBox(height: 16.h),
                  _LabeledField(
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
                  _LabeledField(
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
                  SizedBox(height: 36.h),
                  ListenableBuilder(
                    listenable: _form,
                    builder: (context, _) => PrimaryButton(
                      label: 'Create Account',
                      onPressed: _isComplete ? _submit : null,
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Field label (Medium 16 / 1.4); the input starts 38 below the label's top,
/// as in Figma (e.g. label 153 → field 191).
class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.field});

  final String label;
  final Widget field;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TopAlignedBox(
          minHeight: 38.h,
          child: Text(label, style: AppTextStyles.fieldLabel),
        ),
        field,
      ],
    );
  }
}
