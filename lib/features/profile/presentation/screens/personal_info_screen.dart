import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_back_button.dart';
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

  void _update() {
    if (!_profile.isValid) return;
    FocusScope.of(context).unfocus();
    // TODO: persist via the account API once it exists.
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
                        _header(),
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
                padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, bottomInset + 12.h),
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
    );
  }

  Widget _header() {
    return SizedBox(
      height: 48.w,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: AppBackButton(onPressed: _back),
          ),
          // Figma title for this screen is "Profile".
          Text('Profile', style: AppTextStyles.appBarTitle),
        ],
      ),
    );
  }
}
