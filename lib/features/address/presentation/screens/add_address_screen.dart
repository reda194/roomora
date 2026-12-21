import '../../../../core/widgets/app_message.dart';
import '../../../../core/backend/live_backend.dart';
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
  final _recipient = TextEditingController();
  bool _busy = false;

  late final Listenable _form = Listenable.merge([
    _label,
    _street,
    _city,
    _phone,
    _recipient,
  ]);

  /// Live builds save to the backend, which requires a recipient and a
  /// phone number for every delivery address.
  late final LiveBackend? _live = LiveBackend.maybeOf(context);

  @override
  void initState() {
    super.initState();
    if (LiveBackend.maybeOf(context) != null) {
      _recipient.text = context.read<UserProfileCubit>().state.fullName;
    }
  }

  /// Label, street and city are required; the phone is optional but must
  /// look like a phone number when given.
  bool get _isValid =>
      (_live == null ||
          (_recipient.text.trim().isNotEmpty &&
              UserProfile.isValidPhone(_phone.text))) &&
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
    _recipient.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_isValid || _busy) return;
    FocusScope.of(context).unfocus();
    final live = _live;
    if (live != null) return _saveLive(live);
    final address = context.read<AddressBookCubit>().add(
      label: _label.text,
      street: _street.text,
      city: _city.text,
      phone: _phone.text,
    );
    context.pop(address);
  }

  Future<void> _saveLive(LiveBackend live) async {
    final userId = live.userId;
    if (userId == null) {
      showAppMessage(context, 'Sign in to save delivery addresses.');
      return;
    }
    setState(() => _busy = true);
    try {
      final address = await live.userData.addAddress(
        userId,
        label: _label.text,
        recipientName: _recipient.text,
        phone: _phone.text,
        countryCode: live.config.countryCode,
        city: _city.text,
        street: _street.text,
      );
      if (!mounted) return;
      context.read<AddressBookCubit>().addSaved(address);
      context.pop(address);
    } on Exception {
      if (mounted) {
        showAppMessage(context, 'Could not save the address. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
                          if (_live != null) ...[
                            LabeledField(
                              label: 'Recipient name',
                              field: AppTextField(
                                controller: _recipient,
                                hintText: 'Who receives the delivery',
                                textInputAction: TextInputAction.next,
                                textCapitalization: TextCapitalization.words,
                                autofillHints: const [AutofillHints.name],
                              ),
                            ),
                            SizedBox(height: 16.h),
                          ],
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
                            label: _live != null ? 'City' : 'City, state & ZIP',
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
                            label: _live != null
                                ? 'Phone number'
                                : 'Phone number (optional)',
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
                      onPressed: _isValid && !_busy ? _save : null,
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
