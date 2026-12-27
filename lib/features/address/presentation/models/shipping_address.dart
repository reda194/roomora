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
    this.district = '',
    this.building = '',
    this.unit = '',
    this.postalCode = '',
    this.deliveryNotes = '',
  });

  /// Optional details (backend `addresses` columns); empty when not given.
  final String district;
  final String building;
  final String unit;
  final String postalCode;

  /// Directions for the courier, e.g. "Gate 2, ring twice".
  final String deliveryNotes;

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

  /// One-line form shown on Checkout and Track Order, e.g.
  /// "King Fahd Rd, Building 12, Unit 4, Al Olaya, Riyadh 12211".
  String get full {
    if (isNone) return 'Add a delivery address';
    final cityLine = [city, postalCode].where((s) => s.isNotEmpty).join(' ');
    return [
      street,
      if (building.isNotEmpty) 'Building $building',
      if (unit.isNotEmpty) 'Unit $unit',
      district,
      cityLine,
    ].where((s) => s.isNotEmpty).join(', ');
  }

  /// A copy with the address fields replaced (same [id]).
  ShippingAddress copyWith({
    String? label,
    String? street,
    String? city,
    String? phone,
    String? recipientName,
    String? countryCode,
    String? district,
    String? building,
    String? unit,
    String? postalCode,
    String? deliveryNotes,
  }) => ShippingAddress(
    id: id,
    label: label ?? this.label,
    street: street ?? this.street,
    city: city ?? this.city,
    phone: phone ?? this.phone,
    recipientName: recipientName ?? this.recipientName,
    countryCode: countryCode ?? this.countryCode,
    district: district ?? this.district,
    building: building ?? this.building,
    unit: unit ?? this.unit,
    postalCode: postalCode ?? this.postalCode,
    deliveryNotes: deliveryNotes ?? this.deliveryNotes,
  );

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
    district,
    building,
    unit,
    postalCode,
    deliveryNotes,
  ];
}
