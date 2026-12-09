import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/utils/date_time_format.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/cart/presentation/widgets/cart_item_card.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/checkout/presentation/models/voucher.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/order/presentation/models/order_tracking.dart';
import 'package:roomora/features/order/presentation/screens/order_details_screen.dart';
import 'package:roomora/features/order/presentation/screens/order_history_screen.dart';
import 'package:roomora/features/order/presentation/screens/track_order_screen.dart';

import 'helpers/fonts.dart';

final _placed = DateTime(2026, 12, 9, 14, 50);
late DateTime _now;

OrdersCubit _cubit() {
  _now = _placed;
  return OrdersCubit(clock: () => _now);
}

final _order = CheckoutOrder(
  lines: [
    OrderLine(product: HomeCatalog.newCollections.first),
    OrderLine(product: HomeCatalog.cartSeed[3], quantity: 2),
  ],
  voucher: Voucher.byCode('WELCOME10'),
);

Future<(GoRouter, CartCubit)> _pumpApp(
  WidgetTester tester,
  OrdersCubit orders,
) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  addTearDown(orders.close);
  final cart = CartCubit();
  addTearDown(cart.close);
  final router = GoRouter(
    initialLocation: AppRoutes.orderHistory,
    routes: [
      GoRoute(
        path: AppRoutes.orderHistory,
        builder: (_, __) => const OrderHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.orderDetails,
        builder: (_, s) => OrderDetailsScreen(order: s.extra! as PlacedOrder),
      ),
      GoRoute(
        path: AppRoutes.trackOrder,
        builder: (_, s) => TrackOrderScreen(order: s.extra! as PlacedOrder),
      ),
      GoRoute(
        path: AppRoutes.cart,
        builder: (_, __) => const Scaffold(body: Text('CART')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: orders),
        BlocProvider.value(value: cart),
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

  test('formatClock / formatDate', () {
    expect(formatClock(DateTime(2026, 1, 1, 14, 50)), '02:50 PM');
    expect(formatClock(DateTime(2026, 1, 1, 0, 5)), '12:05 AM');
    expect(formatClock(DateTime(2026, 1, 1, 12)), '12:00 PM');
    expect(formatDate(DateTime(2026, 12, 9)), 'Dec 9, 2026');
  });

  group('Delivery stages (Figma 02:50 → 03:20 → 03:45)', () {
    test('advance with time; delivered orders are completed', () {
      final orders = _cubit();
      final o = orders.place(_order, paidWith: 'Mastercard 5284');
      expect(o.stageAt(_placed), OrderStage.atShop);
      expect(
        o.stageAt(_placed.add(const Duration(minutes: 30))),
        OrderStage.onTheWay,
      );
      expect(
        o.stageAt(_placed.add(const Duration(minutes: 55))),
        OrderStage.delivered,
      );
      expect(orders.withStatus(OrderStatus.inProgress), hasLength(1));
      _now = _placed.add(const Duration(hours: 1));
      expect(orders.withStatus(OrderStatus.completed).single.id, o.id);
    });

    test('tracking reflects the stage', () {
      final orders = _cubit();
      final o = orders.place(_order);
      final atShop = OrderTracking.forOrder(o, now: _placed).steps;
      expect(atShop.map((s) => s.reached), [true, false, false]);
      expect(atShop.map((s) => s.time), ['02:50 PM', '03:20 PM', '03:45 PM']);
      expect(atShop.last.title, _order.address.full);
      expect(atShop.last.label, 'Home');

      final done = OrderTracking.forOrder(
        o,
        now: _placed.add(const Duration(hours: 2)),
      ).steps;
      expect(done.map((s) => s.reached), [true, true, true]);
      expect(done.last.label, 'Delivered');

      // Confirming early delivers now.
      _now = _placed.add(const Duration(minutes: 40));
      orders.markCompleted(o.id);
      final early = orders.byId(o.id)!;
      expect(early.stageAt(_now), OrderStage.delivered);
      expect(formatClock(early.arrivalAt), '03:30 PM');
    });
  });

  testWidgets('History moves an order to "Order completed" on delivery', (
    tester,
  ) async {
    final orders = _cubit()..place(_order);
    await _pumpApp(tester, orders);
    expect(find.byType(CartItemCard), findsNWidgets(2));
    expect(find.text('3 items · \$447.80'), findsOneWidget); // 492 + 5 - 49.20

    _now = _placed.add(const Duration(hours: 1));
    await tester.pump(const Duration(seconds: 30)); // ticker
    expect(find.byType(CartItemCard), findsNothing);
    await tester.tap(find.bySemanticsLabel('Order completed'));
    await tester.pumpAndSettle();
    expect(find.byType(CartItemCard), findsNWidgets(2));
  });

  testWidgets('Completed order → details: receipt, Buy Again, tracking', (
    tester,
  ) async {
    final orders = _cubit()..place(_order, paidWith: 'Mastercard 5284 ****');
    _now = _placed.add(const Duration(hours: 1));
    final (_, cart) = await _pumpApp(tester, orders);
    await tester.tap(find.bySemanticsLabel('Order completed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ox eyes chair'));
    await tester.pumpAndSettle();

    expect(find.byType(OrderDetailsScreen), findsOneWidget);
    expect(find.text('Delivered Dec 9, 2026, 03:45 PM'), findsOneWidget);
    expect(find.text('Mastercard 5284 ****'), findsOneWidget);
    expect(find.text('WELCOME10 · 10% off your order'), findsOneWidget);
    expect(
      find.text('Home · 5285 Farmland Avenue, New York City TX 88212'),
      findsOneWidget,
    );
    expect(find.text(r'$447.80'), findsOneWidget);

    await tester.tap(find.text('View Tracking'));
    await tester.pumpAndSettle();
    expect(find.byType(TrackOrderScreen), findsOneWidget);
    expect(find.text('Delivered'), findsOneWidget);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buy Again'));
    await tester.pumpAndSettle();
    expect(find.text('CART'), findsOneWidget);
    expect(cart.itemCount, 3);
  });

  testWidgets('In-progress details offers Track Order', (tester) async {
    final orders = _cubit();
    final o = orders.place(_order);
    final (router, _) = await _pumpApp(tester, orders);
    router.push(AppRoutes.orderDetails, extra: o);
    await tester.pumpAndSettle();
    expect(
      find.text('Preparing at the shop · arriving 03:45 PM'),
      findsOneWidget,
    );
    expect(find.text('Buy Again'), findsNothing);
    await tester.tap(find.text('Track Order'));
    await tester.pumpAndSettle();
    expect(find.byType(TrackOrderScreen), findsOneWidget);
  });

  testWidgets('Order details matches golden', (tester) async {
    final orders = _cubit()..place(_order, paidWith: 'Mastercard 5284 ****');
    _now = _placed.add(const Duration(hours: 1));
    final (router, _) = await _pumpApp(tester, orders);
    router.push(AppRoutes.orderDetails, extra: orders.state.single);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(OrderDetailsScreen),
      matchesGoldenFile('goldens/order_details.png'),
    );
  });
}
