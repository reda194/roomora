import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/core/widgets/secondary_button.dart';
import 'package:roomora/features/address/presentation/models/shipping_address.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/home/presentation/widgets/framed_image.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/order/presentation/screens/order_history_screen.dart';
import 'package:roomora/features/order/presentation/screens/track_order_screen.dart';

import 'helpers/fonts.dart';

Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  required OrdersCubit orders,
  bool direct = true,
}) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  addTearDown(orders.close);
  final router = GoRouter(
    initialLocation: AppRoutes.orderHistory,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (_, __) => const Scaffold(body: Text('HOME')),
      ),
      GoRoute(
        path: AppRoutes.orderHistory,
        builder: (_, __) => const OrderHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.trackOrder,
        redirect: (_, state) =>
            state.extra is PlacedOrder ? null : AppRoutes.orderHistory,
        builder: (_, state) =>
            TrackOrderScreen(order: state.extra! as PlacedOrder),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: orders),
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
  if (direct) {
    router.push(AppRoutes.trackOrder, extra: orders.state.first);
    await tester.pumpAndSettle();
  }
  return router;
}

/// Figma's state: placed 02:50 PM to "515 San Diego, California", viewed
/// at 03:30 PM (on the way; ETA 03:45 PM).
late DateTime _now;

OrdersCubit _oneOrder() {
  _now = DateTime(2026, 12, 9, 14, 50);
  final orders = OrdersCubit(clock: () => _now)
    ..place(
      CheckoutOrder.single(
        HomeCatalog.cartSeed[4],
      ).withAddress(ShippingAddress.office),
    );
  _now = DateTime(2026, 12, 9, 15, 30);
  return orders;
}

void main() {
  setUpAll(loadPoppins);

  testWidgets('Track Order matches Figma geometry (1:10538)', (tester) async {
    await _pumpApp(tester, orders: _oneOrder());
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Order Tracking')).center.dx, closeTo(214, 1));
    expect(r(find.text('Order Tracking')).top, closeTo(74, 1.5));
    expect(TrackOrderScreen.sheetTop, 362);

    // Courier row: photo at (24, 417.7), 53px; buttons right-aligned.
    final photo = r(find.byType(FramedImage));
    expect(photo.left, 24);
    expect(photo.top, closeTo(417.73, 0.5));
    expect(photo.width, closeTo(53.18, 0.1));
    expect(r(find.text('James')).left, closeTo(24 + 53.18 + 13.29, 0.5));
    final call = r(find.bySemanticsLabel('Call James'));
    expect(call.right, closeTo(404, 0.5));
    expect(call.width, closeTo(44.32, 0.1));
    expect(call.center.dy, closeTo(photo.center.dy, 0.5));
    expect(
      r(find.bySemanticsLabel('Message James')).right,
      closeTo(404 - 44.32 - 8.86, 0.5),
    );

    expect(r(find.text('Progress of your Order')).top, closeTo(505, 1.5));
    // Step rows every 84.83 from 549.6 (text centred on the 46.48 circle).
    for (final (i, title) in [
      'Upbox Bag',
      'On the way',
      '515 San Diego, California',
    ].indexed) {
      final t = r(find.text(title));
      expect(t.left, closeTo(24 + 46.48 + 18.59, 0.5), reason: title);
      expect(t.top, closeTo(549.6 + 84.83 * i + 0.52, 1.5), reason: title);
    }
    // Figma times; "Houser" in Figma is the address label.
    expect(find.text('02:50 PM'), findsOneWidget);
    expect(find.text('03:20 PM'), findsOneWidget);
    expect(find.text('03:45 PM'), findsOneWidget);
    expect(find.text('Office'), findsOneWidget);

    expect(
      r(find.byType(SecondaryButton)),
      const Rect.fromLTWH(24, 824, 380, 56),
    );
  });

  testWidgets('History Track Now opens it; Back to home goes Home', (
    tester,
  ) async {
    await _pumpApp(tester, orders: _oneOrder(), direct: false);
    await tester.tap(find.text('Ox duplo high'));
    await tester.pump();
    await tester.tap(find.text('Track Now'));
    await tester.pumpAndSettle();
    expect(find.byType(TrackOrderScreen), findsOneWidget);

    // Back arrow returns to History.
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(OrderHistoryScreen), findsOneWidget);

    await tester.tap(find.text('Track Now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to home'));
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('Opening /orders/track without an order shows History', (
    tester,
  ) async {
    final router = await _pumpApp(tester, orders: _oneOrder(), direct: false);
    router.go(AppRoutes.trackOrder);
    await tester.pumpAndSettle();
    expect(find.byType(TrackOrderScreen), findsNothing);
    expect(find.byType(OrderHistoryScreen), findsOneWidget);
  });

  testWidgets('Track Order matches golden', (tester) async {
    await _pumpApp(tester, orders: _oneOrder());
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(TrackOrderScreen),
      matchesGoldenFile('goldens/track_order.png'),
    );
  });
}
