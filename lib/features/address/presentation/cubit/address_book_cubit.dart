import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/shipping_address.dart';

/// App-scoped saved delivery addresses. In-memory until the account API
/// exists; seeded with the Figma sample addresses.
class AddressBookCubit extends Cubit<List<ShippingAddress>> {
  AddressBookCubit([List<ShippingAddress> initial = ShippingAddress.samples])
    : _seq = initial.fold(0, (n, a) {
        final v = int.tryParse(a.id.split('-').last) ?? 0;
        return v > n ? v : n;
      }),
      super(List.unmodifiable(initial));

  /// Continues numbering after restored addresses ("address-N").
  int _seq;

  /// Removes every saved address (account deletion).
  void clear() => emit(const []);

  /// Replaces the book with the server's addresses.
  void replaceAll(List<ShippingAddress> addresses) =>
      emit(List.unmodifiable(addresses));

  /// Appends an address already saved on the server (id assigned there).
  void addSaved(ShippingAddress address) =>
      emit(List.unmodifiable([...state, address]));

  /// Replaces the address with the same id (an edit saved elsewhere).
  void replace(ShippingAddress address) => emit(
    List.unmodifiable([
      for (final a in state) a.id == address.id ? address : a,
    ]),
  );

  /// Forgets the address with [id].
  void remove(String id) => emit(
    List.unmodifiable([
      for (final a in state)
        if (a.id != id) a,
    ]),
  );

  /// Saves a new address (an id is assigned) and returns it.
  ShippingAddress add({
    required String label,
    required String street,
    required String city,
    String phone = '',
    String district = '',
    String building = '',
    String unit = '',
    String postalCode = '',
    String deliveryNotes = '',
  }) {
    final address = ShippingAddress(
      id: 'address-${++_seq}',
      label: label.trim(),
      street: street.trim(),
      city: city.trim(),
      phone: phone.trim(),
      district: district.trim(),
      building: building.trim(),
      unit: unit.trim(),
      postalCode: postalCode.trim(),
      deliveryNotes: deliveryNotes.trim(),
    );
    emit(List.unmodifiable([...state, address]));
    return address;
  }
}
