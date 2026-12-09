import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/order/presentation/models/order_tracking.dart';
import 'package:roomora/features/order/presentation/screens/order_details_screen.dart';
import 'package:roomora/features/order/presentation/screens/order_history_screen.dart';
import 'package:roomora/features/order/presentation/screens/order_success_screen.dart';
import 'package:roomora/features/payment/presentation/models/payment_gateway.dart';
import 'package:roomora/features/payment/presentation/screens/payment_failed_screen.dart';
import 'package:roomora/features/payment/presentation/screens/payment_method_screen.dart';

import 'helpers/fonts.dart';

final _placedAt = DateTime(2026, 12, 9, 14, 50);
late DateTime _now;
late OrdersCubit _orders;

Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  required String initial,
  Object? extra,
}) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: initial,
    initialExtra: extra,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (_, __) => const Scaffold(body: Text('HOME')),
      ),
      GoRoute(
        path: AppRoutes.checkout,
        builder: (_, __) => CheckoutScreen(
          order: CheckoutOrder.single(HomeCatalog.newCollections.first),
        ),
      ),
      GoRoute(
        path: AppRoutes.payment,
        builder: (_, s) => PaymentMethodScreen(
          order: s.extra as CheckoutOrder?,
          now: DateTime(2026, 12, 9),
        ),
      ),
      GoRoute(
        path: AppRoutes.paymentFailed,
        builder: (_, s) => PaymentFailedScreen(reason: s.extra! as String),
      ),
      GoRoute(
        path: AppRoutes.orderSuccess,
        builder: (_, s) => switch (s.extra) {
          final PlacedOrder p => OrderSuccessScreen(order: p.order, placed: p),
          _ => const OrderSuccessScreen(),
        },
      ),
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
        builder: (_, __) => const Scaffold(body: Text('TRACK')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _orders),
        BlocProvider(create: (_) => CartCubit()),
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
  return router;
}

void main() {
  setUpAll(loadPoppins);

  setUp(() {
    _now = _placedAt;
    _orders = OrdersCubit(clock: () => _now);
  });
  tearDown(() => _orders.close());

  group('Cancelling', () {
    test('only while at the shop; then it is finished', () {
      final o = _orders.place(
        CheckoutOrder.single(HomeCatalog.cartSeed.first),
        paidWith: 'Mastercard',
      );
      _now = _placedAt.add(const Duration(minutes: 31)); // picked up
      expect(_orders.cancel(o.id), isFalse);

      _now = _placedAt;
      final o2 = _orders.place(CheckoutOrder.single(HomeCatalog.cartSeed[1]));
      _now = _placedAt.add(const Duration(minutes: 10));
      expect(_orders.cancel(o2.id), isTrue);
      final c = _orders.byId(o2.id)!;
      expect(c.stageAt(_now), OrderStage.cancelled);
      expect(c.statusAt(_now), OrderStatus.completed);
      // Even long after, a cancelled order never "delivers".
      expect(
        c.stageAt(_now.add(const Duration(days: 1))),
        OrderStage.cancelled,
      );
      final steps = OrderTracking.forOrder(c, now: _now).steps;
      expect(steps.map((s) => s.reached), [true, false, false]);
      expect(steps.last.label, 'Cancelled');
    });
  });

  testWidgets('Details: cancel at the shop → Cancelled, Buy Again only', (
    tester,
  ) async {
    final o = _orders.place(
      CheckoutOrder.single(HomeCatalog.cartSeed.first),
      paidWith: 'Mastercard 5284 ****',
    );
    await _pumpApp(tester, initial: AppRoutes.orderDetails, extra: o);
    expect(find.text('Cancel Order'), findsOneWidget);

    await tester.tap(find.text('Cancel Order'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel this order?'), findsOneWidget);
    expect(
      find.textContaining('refunded to Mastercard 5284 ****'),
      findsOneWidget,
    );
    await tester.tap(find.text('Keep Order'));
    await tester.pumpAndSettle();
    expect(_orders.byId(o.id)!.isCancelled, isFalse);

    await tester.tap(find.text('Cancel Order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel Order').last);
    await tester.pumpAndSettle();
    expect(_orders.byId(o.id)!.isCancelled, isTrue);
    expect(
      find.text('Order cancelled. Your refund is on its way.'),
      findsOneWidget,
    );
    expect(
      find.text('Cancelled Dec 9, 2026, 02:50 PM · refunded'),
      findsOneWidget,
    );
    expect(find.text('Buy Again'), findsOneWidget);
    expect(find.text('Track Order'), findsNothing);
    expect(find.text('Cancel Order'), findsNothing);
  });

  testWidgets('On the way: no Cancel; History labels cancelled orders', (
    tester,
  ) async {
    final moving = _orders.place(CheckoutOrder.single(HomeCatalog.cartSeed[1]));
    final cancelled = _orders.place(
      CheckoutOrder.single(HomeCatalog.cartSeed[3]),
    );
    _orders.cancel(cancelled.id);
    _now = _placedAt.add(const Duration(minutes: 35));
    final router = await _pumpApp(
      tester,
      initial: AppRoutes.orderDetails,
      extra: moving,
    );
    expect(find.text('Cancel Order'), findsNothing);
    expect(find.text('Track Order'), findsOneWidget);

    router.go(AppRoutes.orderHistory);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Order completed'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Ox eyes chair'), findsOneWidget);
  });

  testWidgets('Declined card → Payment Failed; retry keeps the form', (
    tester,
  ) async {
    final router = await _pumpApp(tester, initial: AppRoutes.checkout);
    router.push(
      AppRoutes.payment,
      extra: CheckoutOrder.single(HomeCatalog.newCollections.first),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), PaymentGateway.declinedTestCard);
    await tester.enterText(fields.at(1), 'Arlene McCoy');
    await tester.enterText(fields.at(2), '12/30');
    await tester.enterText(fields.at(3), '123');
    await tester.pump();
    await tester.tap(find.text('Checkout'));
    await tester.pumpAndSettle();

    expect(find.byType(PaymentFailedScreen), findsOneWidget);
    expect(find.textContaining('Your card was declined.'), findsOneWidget);
    expect(_orders.state, isEmpty); // nothing placed

    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();
    expect(find.byType(PaymentMethodScreen), findsOneWidget);
    expect(find.text('Arlene McCoy'), findsOneWidget); // still filled in

    // A good card goes through; View Order opens that order's details.
    await tester.enterText(fields.at(0), '4242 4242 4242 4242');
    await tester.pump();
    await tester.tap(find.text('Checkout'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderSuccessScreen), findsOneWidget);
    expect(_orders.state.single.paidWith, 'Card **** 4242');
    await tester.tap(find.text('View Order'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderDetailsScreen), findsOneWidget);
    expect(find.text('Card **** 4242'), findsOneWidget);
  });

  testWidgets('Payment Failed: "Use Another Method" returns to Checkout', (
    tester,
  ) async {
    final router = await _pumpApp(tester, initial: AppRoutes.checkout);
    router.push(AppRoutes.payment);
    await tester.pumpAndSettle();
    router.push(AppRoutes.paymentFailed, extra: 'Your card was declined.');
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PaymentFailedScreen),
      matchesGoldenFile('goldens/payment_failed.png'),
    );
    await tester.tap(find.text('Use Another Method'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckoutScreen), findsOneWidget);
  });
}
