import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/address/presentation/models/shipping_address.dart';
import '../../features/checkout/presentation/models/checkout_order.dart';
import '../../features/home/presentation/models/home_models.dart';
import '../../features/order/presentation/cubit/orders_cubit.dart';
import '../../features/profile/presentation/cubit/user_profile_cubit.dart';
import 'api_client.dart';

/// One saved cart line on the server (`cart_items`).
typedef CartLine = ({String productId, int quantity});

/// The signed-in user's own data.
///
/// Reads and writes go to tables protected by row-level security (see the
/// backend migrations), using the user's session, so a user can only reach
/// their own rows. Server-owned operations — prices, stock, order creation —
/// are not done here.
class UserDataRepository {
  UserDataRepository(
    this._db,
    this._api, {
    this.productImagesBucket = 'product-images',
  });

  final SupabaseClient _db;
  final ApiClient _api;
  final String productImagesBucket;

  // ── Profile ─────────────────────────────────────────────────────────

  /// `GET /v1/me`; email comes from the verified access token.
  Future<UserProfile> profile() async {
    final me = await _api.get('me', authenticated: true);
    final (first, last) = splitName(me['fullName'] as String? ?? '');
    return UserProfile(
      firstName: first,
      lastName: last,
      email: me['email'] as String? ?? '',
      phone: me['phone'] as String? ?? '',
    );
  }

  /// Saves name and phone. Email is the sign-in identity and is not
  /// changed here.
  Future<void> updateProfile(String userId, UserProfile profile) => _db
      .from('profiles')
      .update({
        'full_name': profile.fullName,
        'phone': profile.phone.trim().isEmpty ? null : profile.phone.trim(),
      })
      .eq('id', userId);

  /// `DELETE /v1/me`: permanently deletes the account on the server. The
  /// profile, addresses, cart and favorites are removed with it; past orders
  /// are kept by the store, detached from the account. Throws [ApiException]
  /// if nothing was deleted.
  Future<void> deleteAccount() => _api.delete('me', authenticated: true);

  /// "Arlene Mc Coy" → ("Arlene", "Mc Coy").
  static (String, String) splitName(String fullName) {
    final name = fullName.trim();
    final space = name.indexOf(' ');
    if (space < 0) return (name, '');
    return (name.substring(0, space), name.substring(space + 1).trim());
  }

  // ── Addresses ───────────────────────────────────────────────────────

  Future<List<ShippingAddress>> addresses(String userId) async {
    final rows = await _db
        .from('addresses')
        .select(_addressColumns)
        .eq('user_id', userId)
        .order('created_at');
    return [for (final r in rows) _address(r)];
  }

  static const _addressColumns =
      'id, label, recipient_name, phone, country_code, city, street, '
      'district, building, unit, postal_code, delivery_notes';

  Future<ShippingAddress> addAddress(
    String userId, {
    required String label,
    required String recipientName,
    required String phone,
    required String countryCode,
    required String city,
    required String street,
    String district = '',
    String building = '',
    String unit = '',
    String postalCode = '',
    String deliveryNotes = '',
  }) async {
    final row = await _db
        .from('addresses')
        .insert({
          'user_id': userId,
          ..._addressFields(
            label: label,
            recipientName: recipientName,
            phone: phone,
            countryCode: countryCode,
            city: city,
            street: street,
            district: district,
            building: building,
            unit: unit,
            postalCode: postalCode,
            deliveryNotes: deliveryNotes,
          ),
        })
        .select(_addressColumns)
        .single();
    return _address(row);
  }

  /// Saves the edited [address] (row-level security limits it to the
  /// user's own rows) and returns it as stored.
  Future<ShippingAddress> updateAddress(ShippingAddress address) async {
    final row = await _db
        .from('addresses')
        .update(
          _addressFields(
            label: address.label,
            recipientName: address.recipientName,
            phone: address.phone,
            countryCode: address.countryCode,
            city: address.city,
            street: address.street,
            district: address.district,
            building: address.building,
            unit: address.unit,
            postalCode: address.postalCode,
            deliveryNotes: address.deliveryNotes,
          ),
        )
        .eq('id', address.id)
        .select(_addressColumns)
        .single();
    return _address(row);
  }

  /// Deletes a saved address. Past orders keep their own copy of the
  /// shipping details, so they are not affected.
  Future<void> deleteAddress(String id) =>
      _db.from('addresses').delete().eq('id', id);

  /// Column values for an insert or update; blank optional fields are
  /// stored as `null`.
  static Map<String, Object?> _addressFields({
    required String label,
    required String recipientName,
    required String phone,
    required String countryCode,
    required String city,
    required String street,
    required String district,
    required String building,
    required String unit,
    required String postalCode,
    required String deliveryNotes,
  }) {
    String? optional(String v) => v.trim().isEmpty ? null : v.trim();
    return {
      'label': optional(label),
      'recipient_name': recipientName.trim(),
      'phone': phone.trim(),
      'country_code': countryCode.trim().toUpperCase(),
      'city': city.trim(),
      'street': street.trim(),
      'district': optional(district),
      'building': optional(building),
      'unit': optional(unit),
      'postal_code': optional(postalCode),
      'delivery_notes': optional(deliveryNotes),
    };
  }

  ShippingAddress _address(Map<String, dynamic> r) => ShippingAddress(
    id: r['id'] as String,
    label: r['label'] as String? ?? '',
    recipientName: r['recipient_name'] as String,
    phone: r['phone'] as String,
    countryCode: (r['country_code'] as String).trim(),
    city: r['city'] as String,
    street: r['street'] as String,
    district: r['district'] as String? ?? '',
    building: r['building'] as String? ?? '',
    unit: r['unit'] as String? ?? '',
    postalCode: r['postal_code'] as String? ?? '',
    deliveryNotes: r['delivery_notes'] as String? ?? '',
  );

  // ── Favorites ───────────────────────────────────────────────────────

  /// Favorite product ids, most recent first.
  Future<List<String>> favoriteIds(String userId) async {
    final rows = await _db
        .from('favorites')
        .select('product_id')
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return [for (final r in rows) r['product_id'] as String];
  }

  Future<void> addFavorite(String userId, String productId) => _db
      .from('favorites')
      .upsert(
        {'user_id': userId, 'product_id': productId},
        onConflict: 'user_id,product_id',
        ignoreDuplicates: true,
      );

  Future<void> removeFavorite(String userId, String productId) => _db
      .from('favorites')
      .delete()
      .eq('user_id', userId)
      .eq('product_id', productId);

  // ── Cart ────────────────────────────────────────────────────────────

  /// Saved cart lines, most recently changed first.
  Future<List<CartLine>> cartLines(String userId) async {
    final rows = await _db
        .from('cart_items')
        .select('product_id, quantity')
        .eq('user_id', userId)
        .order('updated_at', ascending: false);
    return [
      for (final r in rows)
        (productId: r['product_id'] as String, quantity: r['quantity'] as int),
    ];
  }

  Future<void> setCartQuantity(String userId, String productId, int quantity) =>
      _db.from('cart_items').upsert({
        'user_id': userId,
        'product_id': productId,
        'quantity': quantity,
      }, onConflict: 'user_id,product_id');

  Future<void> removeCartLine(String userId, String productId) => _db
      .from('cart_items')
      .delete()
      .eq('user_id', userId)
      .eq('product_id', productId);

  /// Adds a guest cart to the account cart after sign-in: quantities of the
  /// same product are summed (capped at [maxQuantity]).
  Future<void> mergeGuestCart(
    String userId,
    List<CartLine> guest, {
    int maxQuantity = 99,
  }) async {
    if (guest.isEmpty) return;
    final saved = {
      for (final l in await cartLines(userId)) l.productId: l.quantity,
    };
    await _db.from('cart_items').upsert([
      for (final l in guest)
        {
          'user_id': userId,
          'product_id': l.productId,
          'quantity': ((saved[l.productId] ?? 0) + l.quantity).clamp(
            1,
            maxQuantity,
          ),
        },
    ], onConflict: 'user_id,product_id');
  }

  // ── Orders (created only by the server checkout) ────────────────────

  /// `POST /v1/orders`: places [order] as cash on delivery. Only product ids,
  /// quantities and the saved address id are sent; the server re-prices,
  /// checks stock and decides the delivery fee and total.
  ///
  /// Reuse [idempotencyKey] when retrying the same order so it can never be
  /// placed twice. Throws [ApiException] (e.g. `OUT_OF_STOCK`).
  Future<PlacedOrder> placeOrder(
    CheckoutOrder order, {
    required String idempotencyKey,
  }) async {
    final quantities = <String, int>{};
    for (final line in order.lines) {
      quantities.update(
        line.product.id,
        (q) => q + line.quantity,
        ifAbsent: () => line.quantity,
      );
    }
    final json = await _api.post(
      'orders',
      body: {
        'addressId': order.address.id,
        'items': [
          for (final e in quantities.entries)
            {'productId': e.key, 'quantity': e.value},
        ],
        if (order.note.trim().isNotEmpty) 'customerNote': order.note.trim(),
      },
      headers: {'Idempotency-Key': idempotencyKey},
      authenticated: true,
    );
    return orderFromApi(json);
  }

  /// `POST /v1/orders/:id/cancel`: cancels the user's own order while it is
  /// `placed` or `confirmed` and returns it. Throws [ApiException]
  /// (`ORDER_NOT_CANCELLABLE` once the store has started preparing it).
  Future<PlacedOrder> cancelOrder(String orderId) async {
    final json = await _api.post(
      'orders/${Uri.encodeComponent(orderId)}/cancel',
      body: const {},
      authenticated: true,
    );
    return orderFromApi(json);
  }

  /// Maps an order as the API returns it (`POST /v1/orders`).
  static PlacedOrder orderFromApi(Map<String, dynamic> json) {
    final currency = (json['currency'] as String).trim();
    final shipping = json['shipping'] as Map<String, dynamic>;
    final items = (json['items'] as List).cast<Map<String, dynamic>>();
    double number(Object? v) => (v as num).toDouble();
    return PlacedOrder(
      id: json['id'] as String,
      placedAt: DateTime.parse(json['placedAt'] as String).toLocal(),
      paidWith: json['paymentMethod'] == 'cash_on_delivery'
          ? 'Cash on delivery'
          : '',
      server: ServerOrderInfo(
        orderNumber: json['orderNumber'] as String,
        status: json['status'] as String,
        grandTotal: number(json['grandTotal']),
        currency: currency,
        subtotal: number(json['subtotal']),
        deliveryFee: number(json['deliveryFee']),
        discountTotal: number(json['discountTotal']),
        taxTotal: number(json['taxTotal']),
        paymentStatus: json['paymentStatus'] as String? ?? 'pending_cod',
        customerNote: json['customerNote'] as String? ?? '',
      ),
      order: CheckoutOrder(
        lines: [
          for (final i in items)
            OrderLine(
              quantity: (i['quantity'] as int).clamp(
                OrderLine.minQuantity,
                OrderLine.maxQuantity,
              ),
              product: Product(
                id: i['productId'] as String? ?? i['productName'] as String,
                name: i['productName'] as String,
                price: number(i['unitPrice']),
                currency: currency,
                image: i['imageUrl'] as String? ?? '',
                rating: null,
                reviewCount: null,
                seller: null,
              ),
            ),
        ],
        address: ShippingAddress(
          id: 'order-${json['id']}',
          label: '',
          recipientName: shipping['recipientName'] as String,
          phone: shipping['phone'] as String,
          countryCode: (shipping['countryCode'] as String).trim(),
          city: shipping['city'] as String,
          street: shipping['street'] as String,
          district: shipping['district'] as String? ?? '',
          building: shipping['building'] as String? ?? '',
          unit: shipping['unit'] as String? ?? '',
          postalCode: shipping['postalCode'] as String? ?? '',
          deliveryNotes: shipping['deliveryNotes'] as String? ?? '',
        ),
      ),
    );
  }

  // ── Order history ───────────────────────────────────────────────────

  Future<List<PlacedOrder>> orders(String userId) async {
    final rows = await _db
        .from('orders')
        .select(
          'id, order_number, status, payment_method, payment_status, '
          'customer_note, currency, subtotal, '
          'discount_total, delivery_fee, tax_total, grand_total, '
          'placed_at, shipping_recipient_name, shipping_phone, '
          'shipping_country_code, shipping_city, shipping_street, '
          'shipping_district, shipping_building, shipping_unit, '
          'shipping_postal_code, shipping_delivery_notes, '
          'order_items(product_id, product_name, unit_price, quantity, image_path)',
        )
        .eq('user_id', userId)
        .order('placed_at', ascending: false);
    return [for (final r in rows) _order(r)];
  }

  PlacedOrder _order(Map<String, dynamic> r) {
    final currency = (r['currency'] as String).trim();
    final items = (r['order_items'] as List).cast<Map<String, dynamic>>();
    return PlacedOrder(
      id: r['id'] as String,
      placedAt: DateTime.parse(r['placed_at'] as String).toLocal(),
      paidWith: r['payment_method'] == 'cash_on_delivery'
          ? 'Cash on delivery'
          : '',
      server: ServerOrderInfo(
        orderNumber: r['order_number'] as String,
        status: r['status'] as String,
        grandTotal: (r['grand_total'] as num).toDouble(),
        currency: currency,
        subtotal: (r['subtotal'] as num).toDouble(),
        deliveryFee: (r['delivery_fee'] as num).toDouble(),
        discountTotal: (r['discount_total'] as num).toDouble(),
        taxTotal: (r['tax_total'] as num).toDouble(),
        paymentStatus: r['payment_status'] as String? ?? 'pending_cod',
        customerNote: r['customer_note'] as String? ?? '',
      ),
      order: CheckoutOrder(
        lines: [
          for (final i in items)
            OrderLine(
              quantity: (i['quantity'] as int).clamp(
                OrderLine.minQuantity,
                OrderLine.maxQuantity,
              ),
              product: Product(
                id: i['product_id'] as String? ?? i['product_name'] as String,
                name: i['product_name'] as String,
                price: (i['unit_price'] as num).toDouble(),
                currency: currency,
                image: switch (i['image_path']) {
                  final String path when path.isNotEmpty =>
                    _db.storage.from(productImagesBucket).getPublicUrl(path),
                  _ => '',
                },
                rating: null,
                reviewCount: null,
                seller: null,
              ),
            ),
        ],
        address: ShippingAddress(
          id: 'order-${r['id']}',
          label: '',
          recipientName: r['shipping_recipient_name'] as String,
          phone: r['shipping_phone'] as String,
          countryCode: (r['shipping_country_code'] as String).trim(),
          city: r['shipping_city'] as String,
          street: r['shipping_street'] as String,
          district: r['shipping_district'] as String? ?? '',
          building: r['shipping_building'] as String? ?? '',
          unit: r['shipping_unit'] as String? ?? '',
          postalCode: r['shipping_postal_code'] as String? ?? '',
          deliveryNotes: r['shipping_delivery_notes'] as String? ?? '',
        ),
      ),
    );
  }
}
