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
        .select('id, label, recipient_name, phone, country_code, city, street')
        .eq('user_id', userId)
        .order('created_at');
    return [for (final r in rows) _address(r)];
  }

  Future<ShippingAddress> addAddress(
    String userId, {
    required String label,
    required String recipientName,
    required String phone,
    required String countryCode,
    required String city,
    required String street,
  }) async {
    final row = await _db
        .from('addresses')
        .insert({
          'user_id': userId,
          'label': label.trim().isEmpty ? null : label.trim(),
          'recipient_name': recipientName.trim(),
          'phone': phone.trim(),
          'country_code': countryCode.trim().toUpperCase(),
          'city': city.trim(),
          'street': street.trim(),
        })
        .select('id, label, recipient_name, phone, country_code, city, street')
        .single();
    return _address(row);
  }

  ShippingAddress _address(Map<String, dynamic> r) => ShippingAddress(
    id: r['id'] as String,
    label: r['label'] as String? ?? '',
    recipientName: r['recipient_name'] as String,
    phone: r['phone'] as String,
    countryCode: (r['country_code'] as String).trim(),
    city: r['city'] as String,
    street: r['street'] as String,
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
      },
      headers: {'Idempotency-Key': idempotencyKey},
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
        ),
      ),
    );
  }

  // ── Order history ───────────────────────────────────────────────────

  Future<List<PlacedOrder>> orders(String userId) async {
    final rows = await _db
        .from('orders')
        .select(
          'id, order_number, status, payment_method, currency, subtotal, '
          'discount_total, delivery_fee, tax_total, grand_total, '
          'placed_at, shipping_recipient_name, shipping_phone, '
          'shipping_country_code, shipping_city, shipping_street, '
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
        ),
      ),
    );
  }
}
