import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/address/presentation/cubit/address_book_cubit.dart';
import 'features/address/presentation/models/shipping_address.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/cart/presentation/cubit/cart_cubit.dart';
import 'features/checkout/presentation/models/checkout_order.dart';
import 'features/checkout/presentation/models/voucher.dart';
import 'features/favorites/presentation/cubit/favorites_cubit.dart';
import 'features/home/presentation/models/home_catalog.dart';
import 'features/home/presentation/models/home_models.dart';
import 'features/order/presentation/cubit/courier_chat_cubit.dart';
import 'features/order/presentation/cubit/orders_cubit.dart';
import 'features/profile/presentation/cubit/notification_prefs_cubit.dart';
import 'features/profile/presentation/cubit/security_settings_cubit.dart';
import 'features/profile/presentation/cubit/user_profile_cubit.dart';
import 'features/search/presentation/cubit/search_history_cubit.dart';
import 'features/settings/presentation/cubit/language_cubit.dart';

/// Keeps app-scoped state on the device between launches.
///
/// [load] reads what was saved; each `create…` builds a cubit from it (or
/// from the Figma defaults on first launch / unreadable data) and saves the
/// cubit's state on every change. Products are stored by id and looked up
/// in the catalog, so removed products simply drop out.
// TODO: once the API exists, keep only the session token (in secure
// storage) and cache server data; the server becomes the source of truth.
class AppPersistence {
  AppPersistence(this._prefs);

  final SharedPreferences _prefs;

  static const _prefix = 'roomora.v1.';

  static Future<AppPersistence> load() async =>
      AppPersistence(await SharedPreferences.getInstance());

  /// Account data the demo kept on the device. Live builds keep it on the
  /// server instead (session in secure storage), so it is removed here.
  static const _accountKeys = [
    'auth',
    'cart',
    'favorites',
    'addresses',
    'orders',
    'chats',
    'profile',
  ];

  /// Live builds: carry a cart saved by a previous (demo) build over as the
  /// guest cart — its ids are catalog slugs, which the live catalog still
  /// matches — then delete the demo account data.
  Future<void> migrateToLive({required String guestCartKey}) async {
    final legacyCart = _prefs.getString('${_prefix}cart');
    if (legacyCart != null && !_prefs.containsKey(guestCartKey)) {
      await _prefs.setString(guestCartKey, legacyCart);
    }
    for (final key in _accountKeys) {
      await _prefs.remove('$_prefix$key');
    }
  }

  // ── Cubits ──────────────────────────────────────────────────────────

  AuthCubit createAuth() => _track<AuthCubit, AuthState>(
    'auth',
    AuthCubit(AuthState(account: _prefs.getString('${_prefix}auth'))),
    (s) => s.account,
    raw: true,
  );

  CartCubit createCart() => _track<CartCubit, List<CartItem>>(
    'cart',
    CartCubit(
      _read(
            'cart',
            (j) => [
              for (final e in j as List)
                if (HomeCatalog.byId(e['id'] as String) case final p?)
                  CartItem(product: p, quantity: e['qty'] as int),
            ],
          ) ??
          [for (final p in HomeCatalog.cartSeed) CartItem(product: p)],
    ),
    (s) => [
      for (final i in s) {'id': i.product.id, 'qty': i.quantity},
    ],
  );

  FavoritesCubit createFavorites() => _track<FavoritesCubit, List<Product>>(
    'favorites',
    FavoritesCubit(
      _read('favorites', (j) => _products(j as List)) ??
          HomeCatalog.favoritesSeed,
    ),
    (s) => [for (final p in s) p.id],
  );

  AddressBookCubit createAddressBook() =>
      _track<AddressBookCubit, List<ShippingAddress>>(
        'addresses',
        AddressBookCubit(
          _read('addresses', (j) => [for (final a in j as List) _address(a)]) ??
              ShippingAddress.samples,
        ),
        (s) => [for (final a in s) _addressJson(a)],
      );

  OrdersCubit createOrders() => _track<OrdersCubit, List<PlacedOrder>>(
    'orders',
    OrdersCubit(
      initial:
          _read(
            'orders',
            (j) => [
              for (final o in j as List)
                if (_order(o) case final order?) order,
            ],
          ) ??
          const [],
    ),
    (s) => [for (final o in s) _orderJson(o)],
  );

  CourierChatCubit createCourierChat() {
    final cubit = CourierChatCubit();
    final saved = _read(
      'chats',
      (j) => {
        for (final e in (j as Map<String, dynamic>).entries)
          e.key: [
            for (final m in e.value as List)
              ChatMessage(
                text: m['text'] as String,
                fromCourier: m['courier'] as bool,
                at: DateTime.parse(m['at'] as String),
              ),
          ],
      },
    );
    if (saved != null) {
      for (final e in saved.entries) {
        for (final m in e.value) {
          m.fromCourier
              ? cubit.receive(e.key, m.text, at: m.at)
              : cubit.send(e.key, m.text, at: m.at);
        }
      }
    }
    return _track<CourierChatCubit, Map<String, List<ChatMessage>>>(
      'chats',
      cubit,
      (s) => {
        for (final e in s.entries)
          e.key: [
            for (final m in e.value)
              {
                'text': m.text,
                'courier': m.fromCourier,
                'at': m.at.toIso8601String(),
              },
          ],
      },
    );
  }

  /// [fallback] is used on first launch (live builds pass none).
  SearchHistoryCubit createSearchHistory({
    List<String> fallback = SearchHistoryCubit.seed,
  }) => _track<SearchHistoryCubit, List<String>>(
    'search',
    SearchHistoryCubit(
      _read('search', (j) => [for (final t in j as List) t as String]) ??
          fallback,
    ),
    (s) => s,
  );

  UserProfileCubit createUserProfile() => _track<UserProfileCubit, UserProfile>(
    'profile',
    UserProfileCubit(
      _read(
            'profile',
            (j) => UserProfile(
              firstName: j['first'] as String,
              lastName: j['last'] as String,
              email: j['email'] as String,
              phone: j['phone'] as String,
            ),
          ) ??
          UserProfile.placeholder,
    ),
    (s) => {
      'first': s.firstName,
      'last': s.lastName,
      'email': s.email,
      'phone': s.phone,
    },
  );

  SecuritySettingsCubit createSecuritySettings() =>
      _track<SecuritySettingsCubit, SecuritySettings>(
        'security',
        SecuritySettingsCubit(
          _read(
                'security',
                (j) => SecuritySettings(
                  faceId: j['faceId'] as bool,
                  rememberPassword: j['remember'] as bool,
                  touchId: j['touchId'] as bool,
                ),
              ) ??
              const SecuritySettings(),
        ),
        (s) => {
          'faceId': s.faceId,
          'remember': s.rememberPassword,
          'touchId': s.touchId,
        },
      );

  LanguageCubit createLanguage() => _track<LanguageCubit, String>(
    'language',
    LanguageCubit(
      _prefs.getString('${_prefix}language') ?? AppLanguage.defaultCode,
    ),
    (s) => s,
    raw: true,
  );

  NotificationPrefsCubit createNotificationPrefs() =>
      _track<NotificationPrefsCubit, Map<NotificationTopic, bool>>(
        'notifications',
        NotificationPrefsCubit(
          _read(
            'notifications',
            (j) => {
              for (final t in NotificationTopic.values)
                t:
                    ((j as Map<String, dynamic>)[t.name] as bool?) ??
                    t != NotificationTopic.email,
            },
          ),
        ),
        (s) => {for (final e in s.entries) e.key.name: e.value},
      );

  // ── Plumbing ────────────────────────────────────────────────────────

  /// Saves [cubit]'s state under [key] on every change. [raw] stores a
  /// nullable String as-is (removing the key for `null`).
  C _track<C extends Cubit<S>, S>(
    String key,
    C cubit,
    Object? Function(S state) encode, {
    bool raw = false,
  }) {
    cubit.stream.listen((state) {
      final value = encode(state);
      final k = '$_prefix$key';
      unawaited(
        raw
            ? (value == null
                  ? _prefs.remove(k)
                  : _prefs.setString(k, value as String))
            : _prefs.setString(k, jsonEncode(value)),
      );
    });
    return cubit;
  }

  /// Decodes a saved value; `null` if absent or unreadable.
  T? _read<T>(String key, T Function(dynamic json) decode) {
    final raw = _prefs.getString('$_prefix$key');
    if (raw == null) return null;
    try {
      return decode(jsonDecode(raw));
    } on Object catch (e) {
      debugPrint('AppPersistence: ignoring unreadable "$key" ($e)');
      return null;
    }
  }

  static List<Product> _products(List ids) => [
    for (final id in ids)
      if (HomeCatalog.byId(id as String) case final p?) p,
  ];

  static ShippingAddress _address(dynamic a) => ShippingAddress(
    id: a['id'] as String,
    label: a['label'] as String,
    street: a['street'] as String,
    city: a['city'] as String,
    phone: (a['phone'] as String?) ?? '',
  );

  static Map<String, Object> _addressJson(ShippingAddress a) => {
    'id': a.id,
    'label': a.label,
    'street': a.street,
    'city': a.city,
    'phone': a.phone,
  };

  static PlacedOrder? _order(dynamic o) {
    final lines = [
      for (final l in o['lines'] as List)
        if (HomeCatalog.byId(l['id'] as String) case final p?)
          OrderLine(product: p, quantity: l['qty'] as int),
    ];
    if (lines.isEmpty) return null; // every product left the catalog
    DateTime? date(String k) =>
        o[k] == null ? null : DateTime.parse(o[k] as String);
    return PlacedOrder(
      id: o['id'] as String,
      order: CheckoutOrder(
        lines: lines,
        address: _address(o['address']),
        voucher: o['voucher'] == null
            ? null
            : Voucher.byCode(o['voucher'] as String),
        fromCart: (o['fromCart'] as bool?) ?? false,
      ),
      placedAt: DateTime.parse(o['placedAt'] as String),
      paidWith: (o['paidWith'] as String?) ?? '',
      deliveredAt: date('deliveredAt'),
      cancelledAt: date('cancelledAt'),
    );
  }

  static Map<String, Object?> _orderJson(PlacedOrder o) => {
    'id': o.id,
    'lines': [
      for (final l in o.order.lines) {'id': l.product.id, 'qty': l.quantity},
    ],
    'address': _addressJson(o.order.address),
    'voucher': o.order.voucher?.code,
    'fromCart': o.order.fromCart,
    'placedAt': o.placedAt.toIso8601String(),
    'paidWith': o.paidWith,
    'deliveredAt': o.deliveredAt?.toIso8601String(),
    'cancelledAt': o.cancelledAt?.toIso8601String(),
  };
}
