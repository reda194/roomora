import '../../../../core/widgets/app_message.dart';
import '../../../../core/backend/live_backend.dart';
import '../../../../core/backend/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/toggle_row.dart';
import '../../../auth/presentation/account_data.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/app_switch.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/segmented_tabs.dart';
import '../cubit/security_settings_cubit.dart';

/// Which tab [PasswordSecurityScreen] opens on.
enum PasswordSecurityTab { changePassword, security }

/// Figma: Password (1:9809 empty, 1:9857 filled) and Security (1:9967,
/// 1:10011) — one screen with a "Change password | Security" tab pill at
/// y 135. The header title follows the tab; "Update" (y 824) only shows on
/// the Change password tab.
class PasswordSecurityScreen extends StatefulWidget {
  const PasswordSecurityScreen({
    super.key,
    this.initialTab = PasswordSecurityTab.changePassword,
  });

  final PasswordSecurityTab initialTab;

  /// Minimum new-password length.
  static const int minPasswordLength = 8;

  @override
  State<PasswordSecurityScreen> createState() => _PasswordSecurityScreenState();
}

class _PasswordSecurityScreenState extends State<PasswordSecurityScreen> {
  late PasswordSecurityTab _tab = widget.initialTab;

  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  late final Listenable _form = Listenable.merge([_old, _new, _confirm]);

  bool get _isPasswordValid =>
      _old.text.isNotEmpty &&
      _new.text.length >= PasswordSecurityScreen.minPasswordLength &&
      _new.text != _old.text &&
      _confirm.text == _new.text;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.profile);
    }
  }

  bool _busy = false;

  Future<void> _update() async {
    if (!_isPasswordValid || _busy) return;
    FocusScope.of(context).unfocus();
    final live = LiveBackend.maybeOf(context);
    if (live != null) {
      setState(() => _busy = true);
      try {
        await live.auth.changePassword(
          currentPassword: _old.text,
          newPassword: _new.text,
        );
      } on AuthFailure catch (e) {
        if (mounted) showAppMessage(context, e.message);
        return;
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      if (!mounted) return;
      showAppMessage(context, 'Password updated.');
    }
    _back();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isPassword = _tab == PasswordSecurityTab.changePassword;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(
            title: isPassword ? 'Change Password' : 'Security',
            onBack: _back,
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 24.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GlassAppBar.slot,
                        SizedBox(height: 24.h), // header end 111 → tabs 135
                        SegmentedTabs(
                          labels: const ['Change password', 'Security'],
                          selectedIndex: _tab.index,
                          onSelected: (i) => setState(() {
                            FocusScope.of(context).unfocus();
                            _tab = PasswordSecurityTab.values[i];
                          }),
                        ),
                        if (isPassword) ...[
                          SizedBox(height: 16.h), // tabs end 188 → label 204
                          _passwordFields(),
                        ] else ...[
                          SizedBox(height: 24.h), // tabs end 188 → row 212
                          const _SecurityToggles(),
                        ],
                      ],
                    ),
                  ),
                ),
                if (isPassword)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      24.w,
                      0,
                      24.w,
                      bottomInset + 12.h,
                    ),
                    child: ListenableBuilder(
                      listenable: _form,
                      builder: (context, _) => PrimaryButton(
                        label: 'Update',
                        onPressed: _isPasswordValid ? _update : null,
                      ),
                    ),
                  )
                else
                  // Not in Figma: account deletion (required by the stores
                  // for apps that let users create an account).
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      24.w,
                      0,
                      24.w,
                      bottomInset + 12.h,
                    ),
                    child: Center(
                      child: Semantics(
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _deleteAccount,
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 16.h),
                            child: Text(
                              'Delete Account',
                              style: AppTextStyles.destructiveAction,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteAccount() async {
    // The backend has no account-deletion endpoint yet; wiping only
    // this device would wrongly suggest the account is gone.
    if (LiveBackend.maybeOf(context) != null) {
      showAppMessage(
        context,
        'Account deletion isn’t available in the app yet. Contact '
        'support to delete your account.',
      );
      return;
    }
    final ok = await showConfirmSheet(
      context,
      title: 'Delete your account?',
      message:
          'This permanently removes your account, orders, favorites, saved '
          "addresses and cart. This can't be undone.",
      confirmLabel: 'Delete Account',
      destructive: true,
    );
    if (!ok || !mounted) return;
    deleteAccountData(context);
    context.go(AppRoutes.createAccount);
  }

  /// Old / New / Confirm at 204 / 308 / 412 (fields 38 below each label).
  Widget _passwordFields() {
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabeledField(
            label: 'Old password',
            field: AppTextField(
              controller: _old,
              hintText: 'Enter your old password',
              isPassword: true,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.password],
            ),
          ),
          SizedBox(height: 16.h),
          LabeledField(
            label: 'New password',
            field: AppTextField(
              controller: _new,
              hintText: 'Enter your new password',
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
              hintText: 'Enter your confirm password',
              isPassword: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              onSubmitted: (_) => _update(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Figma Security rows: label (Medium 16 / 24) left, [AppSwitch] right,
/// rows 56 apart (40 + 16) with 2%-black dividers between them.
class _SecurityToggles extends StatelessWidget {
  const _SecurityToggles();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SecuritySettingsCubit>();
    return BlocBuilder<SecuritySettingsCubit, SecuritySettings>(
      builder: (context, s) {
        final rows = [
          ('Face ID', s.faceId, cubit.setFaceId),
          ('Remember Password', s.rememberPassword, cubit.setRememberPassword),
          ('Touch ID', s.touchId, cubit.setTouchId),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) ...[
                SvgPicture.asset(
                  AppAssets.dividerSubtle,
                  width: double.infinity,
                  height: 1,
                  fit: BoxFit.fill,
                ),
                SizedBox(height: 15.h), // divider → next row (56 pitch)
              ],
              ToggleRow(
                label: rows[i].$1,
                value: rows[i].$2,
                onChanged: rows[i].$3,
              ),
              if (i < rows.length - 1) SizedBox(height: 16.h),
            ],
          ],
        );
      },
    );
  }
}
