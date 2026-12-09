import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../cubit/auth_cubit.dart';
import 'verification_screen.dart';

/// Shared layout of the reset screens (the Personal Info form pattern):
/// header, an explanation, fields, and a pinned primary button.
class _ResetScaffold extends StatelessWidget {
  const _ResetScaffold({
    required this.title,
    required this.message,
    required this.fields,
    required this.button,
  });

  final String title;
  final String message;
  final List<Widget> fields;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 24.h),
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 48.w,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: AppBackButton(
                                  onPressed: () => context.canPop()
                                      ? context.pop()
                                      : context.go(AppRoutes.signIn),
                                ),
                              ),
                              Text(title, style: AppTextStyles.appBarTitle),
                            ],
                          ),
                        ),
                        SizedBox(height: 24.h),
                        Text(message, style: AppTextStyles.bodySecondary),
                        SizedBox(height: 24.h),
                        ...fields,
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, bottomInset + 12.h),
                child: button,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Forgot Password — not in Figma. Asks where to send a reset code, then
/// opens [VerificationScreen] for it.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _account = TextEditingController();

  @override
  void dispose() {
    _account.dispose();
    super.dispose();
  }

  bool get _isValid => AuthCubit.isValidAccount(_account.text);

  void _send() {
    if (!_isValid) return;
    FocusScope.of(context).unfocus();
    // TODO: call the send-reset-code API.
    context.push(
      AppRoutes.verification,
      extra: VerificationArgs(
        destination: _account.text.trim(),
        purpose: VerificationPurpose.resetPassword,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _ResetScaffold(
      title: 'Forgot Password',
      message:
          "Enter the email or phone number on your account and we'll send "
          'you a code to reset your password.',
      fields: [
        LabeledField(
          label: 'Email or Phone Number',
          field: AppTextField(
            controller: _account,
            hintText: 'Enter your email or phone number',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [
              AutofillHints.email,
              AutofillHints.telephoneNumber,
            ],
            onSubmitted: (_) => _send(),
          ),
        ),
      ],
      button: ListenableBuilder(
        listenable: _account,
        builder: (context, _) => PrimaryButton(
          label: 'Send Code',
          onPressed: _isValid ? _send : null,
        ),
      ),
    );
  }
}

/// New Password — not in Figma. Reached after the reset code is verified;
/// both fields must match and meet the minimum length.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.account});

  final String account;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late final Listenable _form = Listenable.merge([_password, _confirm]);

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? get _problem {
    if (_password.text.isEmpty) return null;
    if (!AuthCubit.isValidPassword(_password.text)) {
      return 'Use at least ${AuthCubit.minPasswordLength} characters.';
    }
    if (_confirm.text.isNotEmpty && _confirm.text != _password.text) {
      return "Passwords don't match.";
    }
    return null;
  }

  bool get _isValid =>
      AuthCubit.isValidPassword(_password.text) &&
      _confirm.text == _password.text;

  void _reset() {
    if (!_isValid) return;
    FocusScope.of(context).unfocus();
    // TODO: send the new password (with the verified reset token) to the API.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Password updated. Sign in with your new password.'),
      ),
    );
    context.go(AppRoutes.signIn);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) => _ResetScaffold(
        title: 'New Password',
        message: 'Create a new password for ${widget.account}.',
        fields: [
          LabeledField(
            label: 'New password',
            field: AppTextField(
              controller: _password,
              hintText: 'At least ${AuthCubit.minPasswordLength} characters',
              isPassword: true,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
            ),
          ),
          SizedBox(height: 16.h),
          LabeledField(
            label: 'Confirm password',
            field: AppTextField(
              controller: _confirm,
              hintText: 'Re-enter your new password',
              isPassword: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              onSubmitted: (_) => _reset(),
            ),
          ),
          if (_problem case final p?)
            Padding(
              padding: EdgeInsets.only(top: 12.h),
              child: Text(
                p,
                style: AppTextStyles.caption.copyWith(color: AppColors.error),
              ),
            ),
        ],
        button: PrimaryButton(
          label: 'Reset Password',
          onPressed: _isValid ? _reset : null,
        ),
      ),
    );
  }
}
