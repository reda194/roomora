import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/option_card.dart';
import '../cubit/address_book_cubit.dart';
import '../models/shipping_address.dart';

/// "My Addresses" (Profile → Addresses) — not in Figma; the address
/// picker's cards (1:8821 style) as a list. Tap an address to edit or
/// delete it; "Add New Address" opens the form.
class AddressesScreen extends StatelessWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(
            title: 'My Addresses',
            onBack: () => context.canPop()
                ? context.pop()
                : context.go(AppRoutes.profile),
          ),
          child: SafeArea(
            bottom: false,
            child: BlocBuilder<AddressBookCubit, List<ShippingAddress>>(
              builder: (context, addresses) => ListView(
                padding: EdgeInsets.fromLTRB(
                  24.w,
                  16.h,
                  24.w,
                  bottomInset + 24.h,
                ),
                children: [
                  GlassAppBar.slot,
                  SizedBox(height: 24.h),
                  if (addresses.isEmpty) ...[
                    Text(
                      'No saved addresses yet. Add one to check out faster.',
                      style: AppTextStyles.bodySecondary,
                    ),
                    SizedBox(height: 16.h),
                  ],
                  for (final a in addresses) ...[
                    _AddressCard(
                      address: a,
                      onTap: () =>
                          context.push(AppRoutes.editAddress, extra: a),
                    ),
                    SizedBox(height: 16.h),
                  ],
                  AddOptionRow(
                    label: 'Add New Address',
                    onTap: () => context.push(AppRoutes.addAddress),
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

/// White card (radius 15, option-card shadow): pin tile, label, the full
/// address, recipient · phone, and a chevron to the edit form.
class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.address, required this.onTap});

  final ShippingAddress address;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final contact = [
      address.recipientName,
      address.phone,
    ].where((s) => s.isNotEmpty).join(' · ');
    final title = address.label.isEmpty ? 'Address' : address.label;
    return Semantics(
      button: true,
      label: '$title, ${address.full}',
      hint: 'Edit or delete',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(15.r),
            boxShadow: optionCardShadow,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50.w,
                height: 50.w,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: SvgPicture.asset(
                  AppAssets.locationPin,
                  width: 24.w,
                  height: 24.w,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.methodTitle),
                    SizedBox(height: 4.h),
                    Text(address.full, style: AppTextStyles.bodySmall),
                    if (contact.isNotEmpty) ...[
                      SizedBox(height: 4.h),
                      Text(contact, style: AppTextStyles.bodySecondary),
                    ],
                    if (address.deliveryNotes.isNotEmpty) ...[
                      SizedBox(height: 4.h),
                      Text(
                        address.deliveryNotes,
                        style: AppTextStyles.bodySecondary,
                      ),
                    ],
                  ],
                ),
              ),
              RotatedBox(
                quarterTurns: 3,
                child: SvgPicture.asset(
                  AppAssets.chevronDown,
                  width: 20.w,
                  height: 20.w,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
