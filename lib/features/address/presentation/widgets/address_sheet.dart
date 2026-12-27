import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/option_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../cubit/address_book_cubit.dart';
import '../models/shipping_address.dart';

/// Opens the delivery-address picker from Checkout's "Address" row.
/// Resolves to the chosen address, or `null` if dismissed.
Future<ShippingAddress?> showAddressSheet(
  BuildContext context, {
  required String selectedId,
}) {
  return showAppSheet<ShippingAddress>(
    context: context,
    barrierLabel: 'Close delivery addresses',
    blurSigma: 2,
    builder: (_) => AddressSheet(initialSelectedId: selectedId),
  );
}

/// Not in Figma: the Payment Method sheet's layout (1:8821) applied to
/// addresses — saved addresses as option cards, "Add New Address", and
/// "Deliver Here".
class AddressSheet extends StatefulWidget {
  const AddressSheet({super.key, required this.initialSelectedId});

  final String initialSelectedId;

  @override
  State<AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends State<AddressSheet> {
  late String _selectedId = widget.initialSelectedId;

  Future<void> _addNew() async {
    final added = await context.push<ShippingAddress>(AppRoutes.addAddress);
    if (added != null && mounted) setState(() => _selectedId = added.id);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddressBookCubit, List<ShippingAddress>>(
      builder: (context, addresses) {
        final selected = addresses.where((a) => a.id == _selectedId);
        return OptionSheetBody(
          title: 'Delivery Address',
          children: [
            for (final a in addresses) ...[
              OptionCard(
                leading: SvgPicture.asset(
                  AppAssets.locationPin,
                  width: 24.w,
                  height: 24.w,
                ),
                title: a.label,
                detail: a.full,
                selected: a.id == _selectedId,
                onTap: () => setState(() => _selectedId = a.id),
              ),
              SizedBox(height: 16.h),
            ],
            AddOptionRow(label: 'Add New Address', onTap: _addNew),
            if (addresses.isNotEmpty) ...[
              SizedBox(height: 8.h),
              Center(
                child: TextButton(
                  onPressed: () => context.push(AppRoutes.addresses),
                  child: Text(
                    'Edit or delete addresses',
                    style: AppTextStyles.methodTitle,
                  ),
                ),
              ),
            ],
            SizedBox(height: 16.h),
            PrimaryButton(
              label: 'Deliver Here',
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.of(context).pop(selected.first),
            ),
          ],
        );
      },
    );
  }
}
