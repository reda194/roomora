import 'package:equatable/equatable.dart';

/// A delivery address in the user's address book.
class ShippingAddress extends Equatable {
  const ShippingAddress({
    required this.id,
    required this.label,
    required this.street,
    required this.city,
    this.phone = '',
    this.recipientName = '',
    this.countryCode = '',
  });

  /// Who receives the delivery (required by the backend; empty in demo).
  final String recipientName;

  /// ISO 3166-1 alpha-2, e.g. `SA` (required by the backend; empty in demo).
  final String countryCode;

  final String id;

  /// e.g. "Home", "Office".
  final String label;

  /// e.g. "5285 Farmland Avenue".
  final String street;

  /// City / state / ZIP line, e.g. "New York City TX 88212".
  final String city;

  /// Contact number for the courier (optional).
  final String phone;

  /// No address chosen yet (live users without a saved address).
  static const none = ShippingAddress(id: '', label: '', street: '', city: '');

  bool get isNone => id.isEmpty;

  /// One-line form shown on Checkout and Track Order.
  String get full => isNone ? 'Add a delivery address' : '$street, $city';

  // TODO: load the address book from the account API. These are the
  // addresses used in Figma (Checkout 1:8723, Track Order 1:10538).
  static const home = ShippingAddress(
    id: 'home',
    label: 'Home',
    street: '5285 Farmland Avenue',
    city: 'New York City TX 88212',
  );
  static const office = ShippingAddress(
    id: 'office',
    label: 'Office',
    street: '515 San Diego',
    city: 'California',
  );
  static const List<ShippingAddress> samples = [home, office];

  @override
  List<Object?> get props => [
    id,
    label,
    street,
    city,
    phone,
    recipientName,
    countryCode,
  ];
}
