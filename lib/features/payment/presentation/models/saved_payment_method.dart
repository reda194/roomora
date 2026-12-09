import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_assets.dart';

/// A stored way to pay, shown in the Payment Method sheet.
class SavedPaymentMethod extends Equatable {
  const SavedPaymentMethod({
    required this.id,
    required this.title,
    required this.detail,
    required this.logo,
    required this.logoWidth,
    required this.logoHeight,
  });

  final String id;

  /// e.g. "Mastercard".
  final String title;

  /// Masked account detail, e.g. "5284 8922 7424 ****".
  final String detail;

  /// SVG logo and its native size (placed in a 50px tile).
  final String logo;
  final double logoWidth;
  final double logoHeight;

  /// Placeholder methods from Figma (Payemnt, 1:8821); Mastercard is the
  /// one selected there.
  static const List<SavedPaymentMethod> samples = [
    SavedPaymentMethod(
      id: 'paypal',
      title: 'PayPal',
      detail: 'alex*****@mail.com',
      logo: AppAssets.paymentPaypal,
      logoWidth: 16.5,
      logoHeight: 19.5,
    ),
    SavedPaymentMethod(
      id: 'mastercard',
      title: 'Mastercard',
      detail: '5284 8922 7424 ****',
      logo: AppAssets.paymentMastercard,
      logoWidth: 31.6667,
      logoHeight: 19,
    ),
  ];

  static const String defaultSelectedId = 'mastercard';

  @override
  List<Object?> get props => [id];
}
