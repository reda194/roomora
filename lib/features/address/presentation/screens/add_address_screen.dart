import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../profile/presentation/cubit/user_profile_cubit.dart';
import '../cubit/address_book_cubit.dart';

/// "Add Address" — not in Figma; built from the Personal Info form
/// pattern (1:9709): header, labelled fields 16 apart, and a pinned
/// "Save Address" that stays disabled (black @10%) until the form is valid.
/// Saves to the [AddressBookCubit] and pops with the new address.
class AddAddressScreen extends StatefulWidget {
  const AddAddressScreen({super.key});

  @override
  State<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends State<AddAddressScreen> {
  final _label = TextEditingController();
  final _street = TextEditingController();
  final _city = TextEditingController();
  final _phone = TextEditingController();

  late final Listenable _form = Listenable.merge([
    _label,
    _street,
    _city,
    _phone,
  ]);

  /// Label, street and city are required; the phone is optional but must
  /// look like a phone number when given.
  bool get _isValid =>
      _label.text.trim().isNotEmpty &&
      _street.text.trim().isNotEmpty &&
      _city.text.trim().isNotEmpty &&
      (_phone.text.trim().isEmpty || UserProfile.isValidPhone(_phone.text));

  @override
  void dispose() {
    _label.dispose();
    _street.dispose();
    _city.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _save() {
    if (!_isValid) return;
    FocusScope.of(context).unfocus();
    // TODO: save to the account API once it exists.
    final address = context.read<AddressBookCubit>().add(
      label: _label.text,
      street: _street.text,
      city: _city.text,
      phone: _phone.text,
    );
    context.pop(address);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(
            title: 'Add Address',
            onBack: () => context.pop(),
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
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GlassAppBar.slot,
                          SizedBox(height: 24.h),
                          LabeledField(
                            label: 'Address label',
                            field: AppTextField(
                              controller: _label,
                              hintText: 'e.g. Home, Office',
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                            ),
                          ),
                          SizedBox(height: 16.h),
                          LabeledField(
                            label: 'Street address',
                            field: AppTextField(
                              controller: _street,
                              hintText: 'Enter street address',
                              keyboardType: TextInputType.streetAddress,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              autofillHints: const [
                                AutofillHints.streetAddressLine1,
                              ],
                            ),
                          ),
                          SizedBox(height: 16.h),
                          LabeledField(
                            label: 'City, state & ZIP',
                            field: AppTextField(
                              controller: _city,
                              hintText: 'e.g. New York City TX 88212',
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              autofillHints: const [AutofillHints.addressCity],
                            ),
                          ),
                          SizedBox(height: 16.h),
                          LabeledField(
                            label: 'Phone number (optional)',
                            field: AppTextField(
                              controller: _phone,
                              hintText: 'For the courier',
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
                              onSubmitted: (_) => _save(),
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
                      label: 'Save Address',
                      onPressed: _isValid ? _save : null,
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
