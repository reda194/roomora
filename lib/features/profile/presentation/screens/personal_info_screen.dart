import '../../../../core/widgets/app_message.dart';
import '../../../../core/backend/live_backend.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../cubit/user_profile_cubit.dart';

/// Figma: Personal Info — empty (1:9709) and filled (1:9759) states.
///
/// Four labelled fields at 135/239/343/447 (fields 38 below each label);
/// "Update" pinned at y 824 is disabled (black @10%) until every field is
/// valid, then saves to [UserProfileCubit] and returns to Profile.
class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();

  late final Listenable _form = Listenable.merge([
    _first,
    _last,
    _email,
    _phone,
  ]);

  UserProfile get _profile => UserProfile(
    firstName: _first.text,
    lastName: _last.text,
    email: _email.text,
    phone: _phone.text,
  );

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _phone.dispose();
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
    if (!_profile.isValid || _busy) return;
    FocusScope.of(context).unfocus();
    final live = LiveBackend.maybeOf(context);
    if (live != null) {
      final userId = live.userId;
      if (userId == null) {
        showAppMessage(context, 'Sign in to update your profile.');
        return;
      }
      final current = context.read<UserProfileCubit>().state;
      if (_profile.email.trim() != current.email) {
        // The email is the sign-in identity; changing it needs a
        // verified email-change flow that isn't built yet.
        showAppMessage(context, 'Your email can’t be changed here yet.');
        return;
      }
      setState(() => _busy = true);
      try {
        await live.userData.updateProfile(userId, _profile);
      } on Exception {
        if (mounted) {
          showAppMessage(context, 'Could not save your profile. Try again.');
        }
        return;
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      if (!mounted) return;
    }
    context.read<UserProfileCubit>().update(_profile);
    _back();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(title: 'Profile', onBack: _back),
          child: SafeArea(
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
                          GlassAppBar.slot,
                          SizedBox(height: 24.h), // header end 111 → 135
                          LabeledField(
                            label: 'First name',
                            field: AppTextField(
                              controller: _first,
                              hintText: 'Enter your first name',
                              keyboardType: TextInputType.name,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              autofillHints: const [AutofillHints.givenName],
                            ),
                          ),
                          SizedBox(height: 16.h),
                          LabeledField(
                            label: 'Last name',
                            field: AppTextField(
                              controller: _last,
                              hintText: 'Enter your last name',
                              keyboardType: TextInputType.name,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              autofillHints: const [AutofillHints.familyName],
                            ),
                          ),
                          SizedBox(height: 16.h),
                          LabeledField(
                            label: 'Email',
                            field: AppTextField(
                              controller: _email,
                              // Figma: "Enter your email or phone number" —
                              // phone has its own field below.
                              hintText: 'Enter your email',
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                            ),
                          ),
                          SizedBox(height: 16.h),
                          LabeledField(
                            label: 'Phone number',
                            field: AppTextField(
                              controller: _phone,
                              hintText: 'Enter phone number',
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [
                                AutofillHints.telephoneNumber,
                              ],
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[\d\s\-+().]'),
                                ),
                                LengthLimitingTextInputFormatter(20),
                              ],
                              onSubmitted: (_) => _update(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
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
                      onPressed: _profile.isValid ? _update : null,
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
}
