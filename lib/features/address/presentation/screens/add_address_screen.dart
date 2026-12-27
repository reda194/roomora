import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/backend/live_backend.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_message.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../profile/presentation/cubit/user_profile_cubit.dart';
import '../cubit/address_book_cubit.dart';
import '../models/shipping_address.dart';

/// "Add Address" / "Edit Address" — not in Figma; built from the Personal
/// Info form pattern (1:9709): header, labelled fields 16 apart, and a
/// pinned "Save Address" that stays disabled (black @10%) until the form is
/// valid. Optional details (district, building, unit, postal code, courier
/// notes) follow the required fields.
///
/// Adding pops with the new address. Editing ([initial] set) pops with the
/// saved address, and offers "Delete Address", which pops with `null`.
class AddAddressScreen extends StatefulWidget {
  const AddAddressScreen({super.key, this.initial});

  /// The address being edited; `null` adds a new one.
  final ShippingAddress? initial;

  @override
  State<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends State<AddAddressScreen> {
  late final ShippingAddress? _initial = widget.initial;
  bool get _editing => _initial != null;

  late final _label = TextEditingController(text: _initial?.label);
  late final _street = TextEditingController(text: _initial?.street);
  late final _city = TextEditingController(text: _initial?.city);
  late final _phone = TextEditingController(text: _initial?.phone);
  late final _recipient = TextEditingController(text: _initial?.recipientName);
  late final _district = TextEditingController(text: _initial?.district);
  late final _building = TextEditingController(text: _initial?.building);
  late final _unit = TextEditingController(text: _initial?.unit);
  late final _postalCode = TextEditingController(text: _initial?.postalCode);
  late final _notes = TextEditingController(text: _initial?.deliveryNotes);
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
    if (!_editing && LiveBackend.maybeOf(context) != null) {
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
    for (final c in [
      _label,
      _street,
      _city,
      _phone,
      _recipient,
      _district,
      _building,
      _unit,
      _postalCode,
      _notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// The form as an address (id and country kept when editing).
  ShippingAddress _fromForm({required String id, required String country}) =>
      ShippingAddress(
        id: id,
        label: _label.text.trim(),
        recipientName: _recipient.text.trim(),
        phone: _phone.text.trim(),
        countryCode: country,
        street: _street.text.trim(),
        city: _city.text.trim(),
        district: _district.text.trim(),
        building: _building.text.trim(),
        unit: _unit.text.trim(),
        postalCode: _postalCode.text.trim(),
        deliveryNotes: _notes.text.trim(),
      );

  Future<void> _save() async {
    if (!_isValid || _busy) return;
    FocusScope.of(context).unfocus();
    final live = _live;
    if (live != null) return _saveLive(live);
    final book = context.read<AddressBookCubit>();
    if (_initial case final initial?) {
      final edited = _fromForm(id: initial.id, country: initial.countryCode);
      book.replace(edited);
      context.pop(edited);
      return;
    }
    final address = book.add(
      label: _label.text,
      street: _street.text,
      city: _city.text,
      phone: _phone.text,
      district: _district.text,
      building: _building.text,
      unit: _unit.text,
      postalCode: _postalCode.text,
      deliveryNotes: _notes.text,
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
      final book = context.read<AddressBookCubit>();
      final ShippingAddress saved;
      if (_initial case final initial?) {
        saved = await live.userData.updateAddress(
          _fromForm(
            id: initial.id,
            country: initial.countryCode.isEmpty
                ? live.config.countryCode
                : initial.countryCode,
          ),
        );
        book.replace(saved);
      } else {
        saved = await live.userData.addAddress(
          userId,
          label: _label.text,
          recipientName: _recipient.text,
          phone: _phone.text,
          countryCode: live.config.countryCode,
          city: _city.text,
          street: _street.text,
          district: _district.text,
          building: _building.text,
          unit: _unit.text,
          postalCode: _postalCode.text,
          deliveryNotes: _notes.text,
        );
        book.addSaved(saved);
      }
      if (mounted) context.pop(saved);
    } on Exception {
      if (mounted) {
        showAppMessage(context, 'Could not save the address. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final initial = _initial;
    if (initial == null || _busy) return;
    final ok = await showConfirmSheet(
      context,
      title: 'Delete this address?',
      message:
          '"${initial.label.isEmpty ? initial.street : initial.label}" will '
          'be removed from your saved addresses. Orders already placed '
          'keep their delivery details.',
      confirmLabel: 'Delete Address',
      cancelLabel: 'Keep Address',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final live = _live;
    final book = context.read<AddressBookCubit>();
    if (live == null) {
      book.remove(initial.id);
      context.pop();
      return;
    }
    setState(() => _busy = true);
    try {
      await live.userData.deleteAddress(initial.id);
      book.remove(initial.id);
      if (mounted) context.pop();
    } on Exception {
      if (mounted) {
        setState(() => _busy = false);
        showAppMessage(context, 'Could not delete the address. Try again.');
      }
    }
  }

  Widget _field(
    String label,
    TextEditingController controller,
    String hint, {
    TextInputType? keyboardType,
    TextInputAction action = TextInputAction.next,
    Iterable<String>? autofillHints,
    List<TextInputFormatter>? formatters,
    TextCapitalization capitalization = TextCapitalization.words,
    ValueChanged<String>? onSubmitted,
  }) => Padding(
    padding: EdgeInsets.only(bottom: 16.h),
    child: LabeledField(
      label: label,
      field: AppTextField(
        controller: controller,
        hintText: hint,
        keyboardType: keyboardType,
        textInputAction: action,
        textCapitalization: capitalization,
        autofillHints: autofillHints,
        inputFormatters: formatters,
        onSubmitted: onSubmitted,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final live = _live != null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(
            title: _editing ? 'Edit Address' : 'Add Address',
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
                          if (live)
                            _field(
                              'Recipient name',
                              _recipient,
                              'Who receives the delivery',
                              autofillHints: const [AutofillHints.name],
                            ),
                          _field('Address label', _label, 'e.g. Home, Office'),
                          _field(
                            'Street address',
                            _street,
                            'Enter street address',
                            keyboardType: TextInputType.streetAddress,
                            autofillHints: const [
                              AutofillHints.streetAddressLine1,
                            ],
                          ),
                          _field(
                            live ? 'City' : 'City, state & ZIP',
                            _city,
                            live
                                ? 'e.g. Riyadh'
                                : 'e.g. New York City TX 88212',
                            autofillHints: const [AutofillHints.addressCity],
                          ),
                          _field(
                            live ? 'Phone number' : 'Phone number (optional)',
                            _phone,
                            'For the courier',
                            keyboardType: TextInputType.phone,
                            autofillHints: const [
                              AutofillHints.telephoneNumber,
                            ],
                            formatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[\d\s\-+().]'),
                              ),
                              LengthLimitingTextInputFormatter(20),
                            ],
                          ),
                          Padding(
                            padding: EdgeInsets.only(top: 8.h, bottom: 16.h),
                            child: Text(
                              'More details (optional)',
                              style: AppTextStyles.fieldLabel,
                            ),
                          ),
                          _field(
                            'District',
                            _district,
                            'e.g. Al Olaya',
                            autofillHints: const [AutofillHints.sublocality],
                          ),
                          _field(
                            'Building',
                            _building,
                            'Building name or number',
                          ),
                          _field('Apartment / unit', _unit, 'e.g. 4B'),
                          _field(
                            'Postal code',
                            _postalCode,
                            'e.g. 12211',
                            keyboardType: TextInputType.number,
                            autofillHints: const [AutofillHints.postalCode],
                            formatters: [LengthLimitingTextInputFormatter(10)],
                          ),
                          _field(
                            'Notes for the courier',
                            _notes,
                            'e.g. Gate 2, call on arrival',
                            action: TextInputAction.done,
                            capitalization: TextCapitalization.sentences,
                            formatters: [LengthLimitingTextInputFormatter(200)],
                            onSubmitted: (_) => _save(),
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListenableBuilder(
                        listenable: _form,
                        builder: (context, _) => PrimaryButton(
                          label: 'Save Address',
                          onPressed: _isValid && !_busy ? _save : null,
                        ),
                      ),
                      if (_editing) ...[
                        SizedBox(height: 12.h),
                        SecondaryButton(
                          label: 'Delete Address',
                          onPressed: _busy ? null : _delete,
                        ),
                      ],
                    ],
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
