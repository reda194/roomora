import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/shipping_address.dart';

/// App-scoped saved delivery addresses. In-memory until the account API
/// exists; seeded with the Figma sample addresses.
class AddressBookCubit extends Cubit<List<ShippingAddress>> {
  AddressBookCubit([List<ShippingAddress> initial = ShippingAddress.samples])
    : super(List.unmodifiable(initial));

  int _seq = 0;

  /// Removes every saved address (account deletion).
  void clear() => emit(const []);

  /// Saves a new address (an id is assigned) and returns it.
  ShippingAddress add({
    required String label,
    required String street,
    required String city,
    String phone = '',
  }) {
    final address = ShippingAddress(
      id: 'address-${++_seq}',
      label: label.trim(),
      street: street.trim(),
      city: city.trim(),
      phone: phone.trim(),
    );
    emit(List.unmodifiable([...state, address]));
    return address;
  }
}
