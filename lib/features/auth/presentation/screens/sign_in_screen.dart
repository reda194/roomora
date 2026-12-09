import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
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

/// Sign In — not in Figma; the Create Account layout (1:10634) for
/// returning users: title + subtitle, email/phone and password, "Forgot
/// password?", the primary button (disabled until both fields have text),
/// the "Or" divider, social buttons and a link to Create Account.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _account = TextEditingController();
  final _password = TextEditingController();
  late final Listenable _form = Listenable.merge([_account, _password]);
  String? _error;

  bool get _isComplete =>
      _account.text.trim().isNotEmpty && _password.text.isNotEmpty;

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_isComplete) return;
    FocusScope.of(context).unfocus();
    final error = context.read<AuthCubit>().signIn(
      _account.text,
      _password.text,
    );
    if (error == null) {
      context.go(AppRoutes.home);
      return;
    }
    setState(() {
      _error = switch (error) {
        SignInError.invalidAccount => 'Enter a valid email or phone number.',
        SignInError.invalidPassword =>
          'Your password has at least ${AuthCubit.minPasswordLength} '
              'characters.',
      };
    });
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TopAlignedBox(
                    minHeight: 82.h,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sign In', style: AppTextStyles.titleLarge),
                        SizedBox(height: 4.h),
                        Text(
                          'Welcome back! Sign in to continue',
                          style: AppTextStyles.subtitle,
                        ),
                      ],
                    ),
                  ),
                  LabeledField(
                    label: 'Email or Phone Number',
                    field: AppTextField(
                      controller: _account,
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
                      hintText: 'Enter your password',
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => _submit(),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Semantics(
                      button: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => context.push(AppRoutes.forgotPassword),
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          child: Text(
                            'Forgot password?',
                            style: AppTextStyles.link,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_error != null)
                    Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: Text(
                        _error!,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  SizedBox(height: 12.h),
                  ListenableBuilder(
                    listenable: _form,
                    builder: (context, _) => PrimaryButton(
                      label: 'Sign In',
                      onPressed: _isComplete ? _submit : null,
                    ),
                  ),
                  SizedBox(height: 36.h),
                  const OrDivider(),
                  SizedBox(height: 35.6.h),
                  SocialButton(
                    iconAsset: AppAssets.google,
                    label: 'Sign In with Google',
                    // TODO: integrate Google Sign-In.
                    onPressed: () {},
                  ),
                  SizedBox(height: 15.h),
                  SocialButton(
                    iconAsset: AppAssets.facebook,
                    label: 'Sign In with Facebook',
                    // TODO: integrate Facebook Login.
                    onPressed: () {},
                  ),
                  SizedBox(height: 24.h),
                  AuthSwitchLink(
                    question: "Don't have an account?",
                    action: 'Sign Up',
                    onTap: () => context.go(AppRoutes.createAccount),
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
