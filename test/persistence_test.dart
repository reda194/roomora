import 'package:flutter_test/flutter_test.dart';
import 'package:roomora/app_persistence.dart';
import 'package:roomora/features/address/presentation/models/shipping_address.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/checkout/presentation/models/voucher.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/profile/presentation/cubit/notification_prefs_cubit.dart';
import 'package:roomora/features/profile/presentation/cubit/user_profile_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lets the cubits' save listeners run.
Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('first launch: Figma defaults, signed out', () async {
    final p = await AppPersistence.load();
    expect(p.createAuth().state.isSignedIn, isFalse);
    expect(p.createCart().state.length, HomeCatalog.cartSeed.length);
    expect(p.createFavorites().state, HomeCatalog.favoritesSeed);
    expect(p.createAddressBook().state, ShippingAddress.samples);
    expect(p.createOrders().state, isEmpty);
    expect(p.createUserProfile().state, UserProfile.placeholder);
  });

  test('everything round-trips across a restart', () async {
    final first = await AppPersistence.load();
    final auth = first.createAuth()..signIn('arlene@mail.com', 'password1');
    final cart = first.createCart()
      ..clear()
      ..add(HomeCatalog.cartSeed[3], quantity: 2);
    final favorites = first.createFavorites()..clear();
    favorites.toggle(HomeCatalog.cartSeed[4]);
    final book = first.createAddressBook();
    final studio = book.add(
      label: 'Studio',
      street: '12 Park Lane',
      city: 'Austin TX 73301',
      phone: '512-555-0199',
    );
    final orders = first.createOrders();
    final placed = orders.place(
      CheckoutOrder(
        lines: [OrderLine(product: HomeCatalog.cartSeed[0], quantity: 3)],
        address: studio,
        voucher: Voucher.byCode('WELCOME10'),
        fromCart: true,
      ),
      paidWith: 'Card **** 4242',
    );
    final second = orders.place(CheckoutOrder.single(HomeCatalog.cartSeed[1]));
    orders.cancel(second.id);
    final chats = first.createCourierChat()
      ..start(placed.id, courierName: 'James', at: placed.placedAt)
      ..send(placed.id, 'Leave it at the door', at: placed.placedAt);
    first.createSearchHistory()
      ..clear()
      ..add('velvet sofa');
    first.createNotificationPrefs().set(NotificationTopic.email, true);
    first.createSecuritySettings().setFaceId(false);
    first.createLanguage().select('fi');
    first.createUserProfile().update(
      const UserProfile(
        firstName: 'Arlene',
        lastName: 'Smith',
        email: 'arlene@mail.com',
        phone: '802-508-7676',
      ),
    );
    await _flush();

    // "Restart": a new persistence over the same storage.
    final again = await AppPersistence.load();
    expect(again.createAuth().state.account, auth.state.account);
    expect(again.createCart().state, cart.state);
    expect(again.createFavorites().state.map((p) => p.id), [
      HomeCatalog.cartSeed[4].id,
    ]);
    final restoredBook = again.createAddressBook();
    expect(restoredBook.state.last, studio);
    // New ids continue after restored ones.
    expect(
      restoredBook.add(label: 'Gym', street: '1 Main', city: 'Dallas').id,
      isNot(studio.id),
    );

    final restored = again.createOrders();
    final o = restored.byId(placed.id)!;
    expect(o, placed); // lines, address, voucher, fromCart, dates, paidWith
    expect(o.order.total, placed.order.total);
    expect(restored.byId(second.id)!.isCancelled, isTrue);
    expect(
      restored.place(CheckoutOrder.single(HomeCatalog.cartSeed[2])).id,
      'order-3',
    );

    expect(
      again.createCourierChat().thread(placed.id),
      chats.thread(placed.id),
    );
    expect(again.createSearchHistory().state, ['velvet sofa']);
    expect(
      again.createNotificationPrefs().isOn(NotificationTopic.email),
      isTrue,
    );
    expect(again.createSecuritySettings().state.faceId, isFalse);
    expect(again.createLanguage().state, 'fi');
    expect(again.createUserProfile().state.lastName, 'Smith');

    // Signing out is saved too.
    again.createAuth().signOut();
    await _flush();
    expect(
      (await AppPersistence.load()).createAuth().state.isSignedIn,
      isFalse,
    );
  });

  test('unreadable or outdated data falls back safely', () async {
    SharedPreferences.setMockInitialValues({
      'roomora.v1.cart': 'not json',
      'roomora.v1.favorites': '["ox-eyes-chair", "discontinued-sofa"]',
      'roomora.v1.orders':
          '[{"id": "order-1", "lines": '
          '[{"id": "discontinued-sofa", "qty": 1}]}]',
    });
    final p = await AppPersistence.load();
    expect(p.createCart().state.length, HomeCatalog.cartSeed.length);
    expect(p.createFavorites().state.map((f) => f.id), ['ox-eyes-chair']);
    // An order whose products all left the catalog is dropped.
    expect(p.createOrders().state, isEmpty);
  });

  test('a stored order keeps its delivery stage over time', () async {
    final first = await AppPersistence.load();
    final o = first.createOrders().place(
      CheckoutOrder.single(HomeCatalog.cartSeed[0]),
    );
    await _flush();
    final restored = (await AppPersistence.load()).createOrders().byId(o.id)!;
    expect(
      restored.stageAt(o.placedAt.add(const Duration(hours: 2))),
      OrderStage.delivered,
    );
  });
}
