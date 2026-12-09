import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/constants/app_assets.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/cart/presentation/screens/cart_screen.dart';
import 'package:roomora/features/cart/presentation/widgets/cart_item_card.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/home/presentation/models/home_models.dart';
import 'package:roomora/features/home/presentation/screens/home_screen.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/order/presentation/screens/order_history_screen.dart';
import 'package:roomora/features/cart/presentation/widgets/swipe_reveal_delete.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:roomora/features/order/presentation/screens/order_success_screen.dart';
import 'package:roomora/features/payment/presentation/screens/payment_method_screen.dart';
import 'package:roomora/features/payment/presentation/widgets/payment_method_sheet.dart';
import 'package:roomora/features/product/presentation/screens/product_details_screen.dart';
import 'package:roomora/features/search/presentation/cubit/search_history_cubit.dart';

import 'helpers/fonts.dart';

final _seed = HomeCatalog.cartSeed;
late OrdersCubit _orders;

void _setFigmaView(WidgetTester tester) {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
}

/// Home, Cart and Details behind a real router, with app-scoped cubits.
Future<(GoRouter, CartCubit)> _pumpApp(
  WidgetTester tester, {
  String initial = AppRoutes.cart,
  List<Product>? cartProducts,
}) async {
  _setFigmaView(tester);
  final cart = CartCubit.withProducts(cartProducts ?? _seed);
  addTearDown(cart.close);
  final orders = OrdersCubit();
  addTearDown(orders.close);
  _orders = orders;
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: AppRoutes.home, builder: (_, __) => const HomeScreen()),
      GoRoute(path: AppRoutes.cart, builder: (_, __) => const CartScreen()),
      GoRoute(
        path: AppRoutes.orderHistory,
        builder: (_, __) => const OrderHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.checkout,
        builder: (_, s) => CheckoutScreen(order: s.extra! as CheckoutOrder),
      ),
      GoRoute(
        path: AppRoutes.payment,
        builder: (_, s) =>
            PaymentMethodScreen(order: s.extra as CheckoutOrder?),
      ),
      GoRoute(
        path: AppRoutes.orderSuccess,
        builder: (_, s) => switch (s.extra) {
          final PlacedOrder p => OrderSuccessScreen(order: p.order, placed: p),
          final CheckoutOrder o => OrderSuccessScreen(order: o),
          _ => const OrderSuccessScreen(),
        },
      ),
      GoRoute(
        path: AppRoutes.productDetails,
        builder: (_, s) => ProductDetailsScreen(product: s.extra! as Product),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: cart),
        BlocProvider(create: (_) => SearchHistoryCubit()),
        BlocProvider.value(value: orders),
      ],
      child: ScreenUtilInit(
        designSize: RoomoraApp.designSize,
        builder: (_, __) => MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (router, cart);
}

void main() {
  setUpAll(loadPoppins);

  group('CartCubit', () {
    final a = _seed[0], b = _seed[1];

    test('add prepends new items and bumps existing ones', () {
      final cart = CartCubit();
      cart.add(a);
      cart.add(b);
      expect(cart.state.map((i) => i.product.id), [b.id, a.id]);
      cart.add(a, quantity: 2);
      expect(cart.itemFor(a.id)?.quantity, 3);
      expect(cart.state.length, 2);
    });

    test('quantity is clamped; totals; remove and clear', () {
      final cart = CartCubit.withProducts([a, b]); // 172 + 120
      cart.setQuantity(a.id, 0);
      expect(cart.itemFor(a.id)?.quantity, 1);
      cart.setQuantity(a.id, 500);
      expect(cart.itemFor(a.id)?.quantity, CartItem.maxQuantity);
      cart.setQuantity(a.id, 2);
      expect(cart.itemCount, 3);
      expect(cart.subtotal, 172 * 2 + 120);
      cart.remove(a.id);
      expect(cart.state.single.product.id, b.id);
      cart.clear();
      expect(cart.state, isEmpty);
    });
  });

  testWidgets('Cart matches Figma geometry at 428x926', (tester) async {
    await _pumpApp(tester);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Add to Cart')).center.dx, closeTo(214, 1));

    // Cards: 380x115 at x 24, tops 135 / 266 / 397 / … (16 apart).
    final cards = find.byType(CartItemCard);
    for (var i = 0; i < 4; i++) {
      final card = r(cards.at(i));
      expect(card.left, closeTo(24, 0.5));
      expect(card.size, const Size(380, 115));
      expect(card.top, closeTo(135 + i * 131, 1), reason: 'card $i');
    }
    expect(find.text('Duplo high chair'), findsOneWidget);
    expect(find.text('D4 lounge arm wood'), findsOneWidget);
  });

  testWidgets('Steppers update the cart; minus stops at 1', (tester) async {
    final (_, cart) = await _pumpApp(tester);
    final first = find.byType(CartItemCard).first;
    Finder inFirst(String label) =>
        find.descendant(of: first, matching: find.bySemanticsLabel(label));

    await tester.tap(inFirst('Increase quantity'));
    await tester.pump();
    expect(cart.itemFor(_seed[0].id)?.quantity, 2);
    await tester.tap(inFirst('Decrease quantity'));
    await tester.tap(inFirst('Decrease quantity')); // disabled at 1
    await tester.pump();
    expect(cart.itemFor(_seed[0].id)?.quantity, 1);
  });

  testWidgets('Swipe right reveals the trash (Figma x 24 → 82); tap deletes', (
    tester,
  ) async {
    final (_, cart) = await _pumpApp(tester);
    final oxEyes = find.byType(CartItemCard).at(3); // Figma's swiped item
    await tester.drag(oxEyes, const Offset(80, 0));
    await tester.pumpAndSettle();

    expect(tester.getRect(oxEyes).left, closeTo(82, 0.5));
    // Figma: 38px "Delete" frame at (24, 566); icon 28.5x31.67 centred in it.
    final icon = tester.getRect(
      find.descendant(
        of: find.byType(SwipeRevealDelete).at(3), // every row has its own
        matching: find.byWidgetPredicate(
          (w) =>
              w is SvgPicture &&
              w.bytesLoader.toString().contains(AppAssets.delete),
        ),
      ),
    );
    expect(icon.center.dx, closeTo(24 + 19, 0.5));
    expect(icon.center.dy, closeTo(566 + 19, 1));
    expect(icon.width, closeTo(28.5, 0.01));
    expect(icon.height, closeTo(31.6667, 0.01));

    await tester.tapAt(icon.center);
    await tester.pumpAndSettle();
    expect(cart.itemFor('ox-eyes-chair'), isNull);
    expect(cart.state.length, _seed.length - 1);
  });

  testWidgets('Short swipe springs back; tapping an open card closes it', (
    tester,
  ) async {
    final (_, cart) = await _pumpApp(tester);
    final first = find.byType(CartItemCard).first;

    await tester.drag(first, const Offset(20, 0)); // under half the reveal
    await tester.pumpAndSettle();
    expect(tester.getRect(first).left, closeTo(24, 0.5));

    await tester.drag(first, const Offset(80, 0));
    await tester.pumpAndSettle();
    // The open card's overlay intentionally catches this tap.
    await tester.tap(find.text('Duplo high chair'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.getRect(first).left, closeTo(24, 0.5)); // closed …
    expect(find.byType(ProductDetailsScreen), findsNothing); // … not opened
    expect(cart.state.length, _seed.length);
  });

  testWidgets('Screen readers can remove via a custom action', (tester) async {
    final (_, cart) = await _pumpApp(tester, cartProducts: [_seed[0]]);
    final semantics = tester.widget<Semantics>(
      find
          .descendant(
            of: find.byType(SwipeRevealDelete),
            matching: find.byType(Semantics),
          )
          .first,
    );
    final actions = semantics.properties.customSemanticsActions!;
    expect(actions.keys.single.label, 'Remove Duplo high chair');
    actions.values.single(); // what VoiceOver's "Remove" action runs
    await tester.pumpAndSettle();
    expect(cart.state, isEmpty);
    expect(find.text('Your cart is empty'), findsOneWidget);
  });

  testWidgets('Summary sheet matches Figma and follows the cart', (
    tester,
  ) async {
    final (_, cart) = await _pumpApp(tester);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.text('Sub Total')).top, closeTo(703, 1.5));
    expect(r(find.text('Shipping')).top, closeTo(738, 1.5));
    expect(r(find.text('Order total')).top, closeTo(789, 1.5));
    final button = r(find.widgetWithText(FilledButton, 'Continue'));
    expect(button.top, closeTo(824, 0.5));
    expect(button.size, const Size(380, 56));
    expect(find.text('FREE'), findsOneWidget);

    // 172 + 120 + 115 + 160 + 175 + 185 = 927.
    expect(find.text(r'$927.00'), findsNWidgets(2)); // sub + order total
    cart.setQuantity(_seed[0].id, 2);
    await tester.pumpAndSettle(); // cubit changes are delivered async
    expect(find.text(r'$1099.00'), findsNWidgets(2));
  });

  testWidgets('Continue checks out the whole cart; paying empties it', (
    tester,
  ) async {
    final (_, cart) = await _pumpApp(tester);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    final checkout = tester.widget<CheckoutScreen>(find.byType(CheckoutScreen));
    expect(checkout.order.fromCart, isTrue);
    expect(checkout.order.lines.map((l) => l.product.id), [
      for (final p in _seed) p.id,
    ]);
    // \$927 ≥ \$500: free delivery, as the Cart said.
    expect(checkout.order.deliveryFee, 0);
    expect(find.text('Items (6x):'), findsOneWidget);

    // A quantity change at Checkout is mirrored in the cart.
    await tester.tap(find.bySemanticsLabel('Increase quantity').first);
    await tester.pump();
    expect(cart.itemFor(_seed[0].id)?.quantity, 2);

    // Pay with the saved card → order recorded, cart emptied.
    await tester.tap(find.bySemanticsLabel('Select Payment method'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(PaymentMethodSheet),
        matching: find.text('Checkout'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(OrderSuccessScreen), findsOneWidget);
    expect(_orders.state.single.order.itemCount, 7);
    expect(_orders.state.single.paidWith, startsWith('Mastercard'));
    expect(cart.state, isEmpty);
  });

  testWidgets('Under \$500 the cart shows the \$5 delivery fee', (
    tester,
  ) async {
    await _pumpApp(tester, cartProducts: [_seed[0]]);
    expect(find.text('FREE'), findsNothing);
    expect(find.text(r'$5.00'), findsOneWidget);
    expect(find.text(r'$177.00'), findsOneWidget); // 172 + 5
  });

  testWidgets('Tapping an item opens its details', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('B2 lounge chair'));
    await tester.pumpAndSettle();
    final details = tester.widget<ProductDetailsScreen>(
      find.byType(ProductDetailsScreen),
    );
    expect(details.product.id, _seed[1].id);
  });

  testWidgets('Home basket opens the Cart; Bag tab opens Order history', (
    tester,
  ) async {
    final (router, _) = await _pumpApp(tester, initial: AppRoutes.home);
    await tester.tap(find.bySemanticsLabel('Basket'));
    await tester.pumpAndSettle();
    expect(find.byType(CartScreen), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Bag'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderHistoryScreen), findsOneWidget);
  });

  testWidgets('Carousel basket button adds to the cart with feedback', (
    tester,
  ) async {
    final (_, cart) = await _pumpApp(
      tester,
      initial: AppRoutes.home,
      cartProducts: const [],
    );
    await tester.tap(find.bySemanticsLabel('Add Elegant Armchair to basket'));
    await tester.pumpAndSettle(); // snackbar entrance animation
    expect(cart.itemFor('elegant-armchair')?.quantity, 1);
    expect(find.text('Elegant Armchair added to cart'), findsOneWidget);
    // The snackbar floats above the bottom navigation bar.
    // (Measure the visible card: SnackBar's own rect includes its margin.)
    final card = find
        .descendant(of: find.byType(SnackBar), matching: find.byType(Material))
        .first;
    expect(
      tester.getRect(card).bottom,
      lessThanOrEqualTo(tester.getRect(find.bySemanticsLabel('Scan')).top),
    );

    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();
    expect(find.byType(CartScreen), findsOneWidget);
    expect(find.text('Elegant Armchair'), findsOneWidget);
  });

  testWidgets('Cart matches golden (Figma items)', (tester) async {
    await _pumpApp(tester);
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(CartScreen),
      matchesGoldenFile('goldens/cart.png'),
    );
  });

  testWidgets('Cart swiped state matches golden (Figma 1:8118)', (
    tester,
  ) async {
    await _pumpApp(tester);
    await tester.drag(find.byType(CartItemCard).at(3), const Offset(80, 0));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(CartScreen),
      matchesGoldenFile('goldens/cart_swiped.png'),
    );
  });
}
