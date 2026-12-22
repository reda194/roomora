import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../features/address/presentation/cubit/address_book_cubit.dart';
import '../../features/address/presentation/models/shipping_address.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/cart/presentation/cubit/cart_cubit.dart';
import '../../features/favorites/presentation/cubit/favorites_cubit.dart';
import '../../features/home/presentation/cubit/catalog_cubit.dart';
import '../../features/home/presentation/models/home_models.dart';
import '../../features/order/presentation/cubit/orders_cubit.dart';
import '../../features/profile/presentation/cubit/user_profile_cubit.dart';
import 'api_client.dart';
import 'live_backend.dart';
import 'user_data_repository.dart';

/// Keeps the app-scoped cubits in step with the backend in live builds.
///
/// - Loads the catalog, then the signed-in user's profile, addresses,
///   favorites, cart and orders (or the device's guest cart).
/// - Watches cart and favorites changes made anywhere in the UI and writes
///   the difference to the server; on failure it reloads the server copy
///   (the source of truth) and reports [messages].
/// - On sign-in merges the guest cart into the account cart; on sign-out
///   clears account data from memory.
class LiveSync {
  LiveSync({
    required this.backend,
    required this.catalog,
    required this.auth,
    required this.profile,
    required this.addresses,
    required this.favorites,
    required this.cart,
    required this.orders,
    SharedPreferences? prefs,
  }) : _prefs = prefs;

  final LiveBackend backend;
  final CatalogCubit catalog;
  final AuthCubit auth;
  final UserProfileCubit profile;
  final AddressBookCubit addresses;
  final FavoritesCubit favorites;
  final CartCubit cart;
  final OrdersCubit orders;
  SharedPreferences? _prefs;

  static const guestCartKey = 'roomora.v2.guest_cart';

  final _messages = StreamController<String>.broadcast();
  final _subscriptions = <StreamSubscription<Object?>>[];

  /// User-facing sync errors (shown as snackbars).
  Stream<String> get messages => _messages.stream;

  /// Account whose data is loaded, or `null` (guest).
  String? _userId;
  bool _synced = false;

  /// Cubit states produced by applying server data. Bloc delivers state
  /// changes asynchronously, so these are recognized by identity (each
  /// emit is a new list) rather than with a flag, and are not echoed back.
  List<CartItem>? _appliedCart;
  List<Product>? _appliedFavorites;

  List<CartItem> _lastCart = const [];
  List<Product> _lastFavorites = const [];

  /// Notifies when user data finishes loading (screens may show spinners).
  final ValueNotifier<bool> loadingUserData = ValueNotifier(false);

  Future<void> start() async {
    _prefs ??= await SharedPreferences.getInstance();
    _subscriptions
      ..add(cart.stream.listen(_onCartChanged))
      ..add(favorites.stream.listen(_onFavoritesChanged))
      ..add(backend.auth.changes.listen(_onAuthChange, onError: (_) {}));
    await catalog.load();
    await _syncSession();
  }

  /// Retries after a failed catalog load (pull-to-retry on Home).
  Future<void> reloadCatalog() async {
    await catalog.load();
    if (_userId != null) {
      await _loadUserData(_userId!);
    } else {
      _restoreGuestCart();
    }
  }

  Future<void> dispose() async {
    for (final s in _subscriptions) {
      await s.cancel();
    }
    await _messages.close();
    loadingUserData.dispose();
  }

  // ── Session ─────────────────────────────────────────────────────────

  void _onAuthChange(sb.AuthState change) {
    switch (change.event) {
      case sb.AuthChangeEvent.signedIn:
      case sb.AuthChangeEvent.initialSession:
      case sb.AuthChangeEvent.signedOut:
        unawaited(_syncSession());
      default:
        break;
    }
  }

  Future<void> _syncSession() async {
    final user = backend.auth.currentUser;
    // The first sync always runs (a guest start must restore the cart).
    if (_synced && user?.id == _userId) return;
    _synced = true;
    if (user == null) {
      _userId = null;
      final guest = _guestItems();
      // One emit per cubit: the guest cart replaces the account cart.
      _apply(() {
        auth.signOut();
        profile.update(UserProfile.empty);
        addresses.clear();
        favorites.clear();
        orders.clear();
        cart.replaceAll(guest);
      });
      return;
    }
    final wasGuest = _userId == null;
    _userId = user.id;
    auth.signedUp(user.email ?? '');
    if (wasGuest) {
      await _mergeGuestCart(user.id);
      await _mergeGuestFavorites(user.id);
    }
    await _loadUserData(user.id);
  }

  /// Favorites liked before signing in are added to the account.
  Future<void> _mergeGuestFavorites(String userId) async {
    final liked = [for (final p in favorites.state) p.id];
    if (liked.isEmpty) return;
    try {
      await Future.wait([
        for (final id in liked) backend.userData.addFavorite(userId, id),
      ]);
    } on Exception {
      _report('Could not save your favorites to your account.');
    }
  }

  Future<void> _mergeGuestCart(String userId) async {
    final guest = _readGuestCart();
    if (guest.isEmpty) return;
    try {
      await backend.userData.mergeGuestCart(userId, guest);
      await _prefs?.remove(guestCartKey);
    } on Exception {
      _report('Could not move your guest cart to your account.');
    }
  }

  Future<void> _loadUserData(String userId) async {
    if (catalog.state.status != CatalogStatus.ready) return;
    loadingUserData.value = true;
    final data = backend.userData;
    try {
      final results = await Future.wait<Object>([
        data.profile(),
        data.addresses(userId),
        data.favoriteIds(userId),
        data.cartLines(userId),
        data.orders(userId),
      ]);
      if (_userId != userId) return; // signed out meanwhile
      _apply(() {
        profile.update(results[0] as UserProfile);
        addresses.replaceAll(results[1] as List<ShippingAddress>);
        favorites.replaceAll([
          for (final id in results[2] as List<String>)
            if (catalog.byId(id) case final p?) p,
        ]);
        cart.replaceAll([
          for (final line in results[3] as List<CartLine>)
            if (catalog.byId(line.productId) case final p?)
              CartItem(product: p, quantity: line.quantity),
        ]);
        orders.replaceAll(results[4] as List<PlacedOrder>);
      });
    } on ApiException catch (e) {
      _report(e.userMessage);
    } on Exception {
      _report('Could not load your account. Pull to refresh or try later.');
    } finally {
      loadingUserData.value = false;
    }
  }

  /// Records an order the server just placed. The server also removed the
  /// bought products from the saved cart, so the cart is reloaded from it.
  Future<void> orderPlaced(PlacedOrder placed) async {
    orders.addServerOrder(placed);
    final userId = _userId;
    if (userId != null) await _reloadCart(userId);
  }

  /// Forgets the account after `DELETE /v1/me` succeeded, without writing
  /// anything back to the deleted server rows, then ends the local session.
  Future<void> accountDeleted() async {
    // Set first: later cart/favorites changes must not reach the server.
    _userId = null;
    _synced = true;
    await _prefs?.remove(guestCartKey);
    _apply(() {
      auth.signOut();
      profile.update(UserProfile.empty);
      addresses.clear();
      favorites.clear();
      orders.clear();
      cart.replaceAll(const []);
    });
    await backend.auth.signOutLocally();
  }

  /// Reloads orders (Order history pull-to-refresh).
  Future<void> refreshOrders() async {
    final userId = _userId;
    if (userId == null) return;
    try {
      final list = await backend.userData.orders(userId);
      if (_userId == userId) orders.replaceAll(list);
    } on Exception {
      _report('Could not load your orders.');
    }
  }

  // ── Cart ────────────────────────────────────────────────────────────

  void _onCartChanged(List<CartItem> next) {
    final previous = _lastCart;
    _lastCart = next;
    if (identical(next, _appliedCart)) return;
    final userId = _userId;
    if (userId == null) {
      _writeGuestCart(next);
      return;
    }
    final before = {for (final i in previous) i.product.id: i.quantity};
    final after = {for (final i in next) i.product.id: i.quantity};
    final writes = <Future<void>>[
      for (final e in after.entries)
        if (before[e.key] != e.value)
          backend.userData.setCartQuantity(userId, e.key, e.value),
      for (final id in before.keys)
        if (!after.containsKey(id)) backend.userData.removeCartLine(userId, id),
    ];
    if (writes.isEmpty) return;
    Future.wait(writes).catchError((Object _) async {
      _report('Could not update your cart. Showing the saved cart.');
      await _reloadCart(userId);
      return const <void>[];
    });
  }

  Future<void> _reloadCart(String userId) async {
    try {
      final lines = await backend.userData.cartLines(userId);
      if (_userId != userId) return;
      _apply(
        () => cart.replaceAll([
          for (final l in lines)
            if (catalog.byId(l.productId) case final p?)
              CartItem(product: p, quantity: l.quantity),
        ]),
      );
    } on Exception {
      // Keep what is on screen; the next change will retry.
    }
  }

  List<CartLine> _readGuestCart() {
    final raw = _prefs?.getString(guestCartKey);
    if (raw == null) return const [];
    try {
      return [
        for (final e in jsonDecode(raw) as List)
          if (catalog.byId(e['id'] as String) case final p?)
            (productId: p.id, quantity: (e['qty'] as int).clamp(1, 99)),
      ];
    } on Object {
      return const [];
    }
  }

  List<CartItem> _guestItems() => [
    for (final l in _readGuestCart())
      if (catalog.byId(l.productId) case final p?)
        CartItem(product: p, quantity: l.quantity),
  ];

  void _restoreGuestCart() {
    final items = _guestItems();
    _apply(() => cart.replaceAll(items));
  }

  void _writeGuestCart(List<CartItem> items) {
    final prefs = _prefs;
    if (prefs == null) return;
    if (items.isEmpty) {
      unawaited(prefs.remove(guestCartKey));
      return;
    }
    unawaited(
      prefs.setString(
        guestCartKey,
        jsonEncode([
          for (final i in items) {'id': i.product.id, 'qty': i.quantity},
        ]),
      ),
    );
  }

  // ── Favorites ───────────────────────────────────────────────────────

  void _onFavoritesChanged(List<Product> next) {
    final previous = _lastFavorites;
    _lastFavorites = next;
    if (identical(next, _appliedFavorites)) return;
    final userId = _userId;
    if (userId == null) return; // the UI asks guests to sign in first
    final before = {for (final p in previous) p.id};
    final after = {for (final p in next) p.id};
    final writes = <Future<void>>[
      for (final id in after.difference(before))
        backend.userData.addFavorite(userId, id),
      for (final id in before.difference(after))
        backend.userData.removeFavorite(userId, id),
    ];
    if (writes.isEmpty) return;
    Future.wait(writes).catchError((Object _) async {
      _report('Could not update your favorites.');
      try {
        final ids = await backend.userData.favoriteIds(userId);
        if (_userId == userId) {
          _apply(
            () => favorites.replaceAll([
              for (final id in ids)
                if (catalog.byId(id) case final p?) p,
            ]),
          );
        }
      } on Exception {
        // Keep the screen as is.
      }
      return const <void>[];
    });
  }

  // ── Helpers ─────────────────────────────────────────────────────────

  /// Applies server/guest data to the cubits. Each call must emit at most
  /// once per cubit (only the final state is recognized as applied).
  void _apply(void Function() change) {
    change();
    _appliedCart = _lastCart = cart.state;
    _appliedFavorites = _lastFavorites = favorites.state;
  }

  void _report(String message) {
    if (!_messages.isClosed) _messages.add(message);
  }
}
