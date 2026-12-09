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
import 'package:roomora/core/widgets/secondary_button.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/home/presentation/screens/home_screen.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/order/presentation/screens/order_success_screen.dart';
import 'package:roomora/features/payment/presentation/screens/payment_method_screen.dart';
import 'package:roomora/features/search/presentation/cubit/search_history_cubit.dart';

import 'helpers/fonts.dart';

void _setFigmaView(WidgetTester tester) {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
}

Future<void> _pump(WidgetTester tester) async {
  _setFigmaView(tester);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: RoomoraApp.designSize,
      builder: (_, __) => const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: OrderSuccessScreen(),
      ),
    ),
  );
  await tester.pump();
}

Finder _svg(String asset) => find.byWidgetPredicate(
  (w) => w is SvgPicture && w.bytesLoader.toString().contains(asset),
);

/// Home ← Payment → (go) Order success, as in the real flow.
Future<GoRouter> _pumpFlow(WidgetTester tester) async {
  _setFigmaView(tester);
  final order = CheckoutOrder.single(HomeCatalog.newCollections.first);
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(path: AppRoutes.home, builder: (_, __) => const HomeScreen()),
      GoRoute(
        path: AppRoutes.payment,
        builder: (_, s) => PaymentMethodScreen(
          order: s.extra as CheckoutOrder?,
          now: DateTime(2026, 1, 15),
        ),
      ),
      GoRoute(
        path: AppRoutes.orderSuccess,
        builder: (_, s) => switch (s.extra) {
          final PlacedOrder p => OrderSuccessScreen(order: p.order, placed: p),
          final CheckoutOrder o => OrderSuccessScreen(order: o),
          _ => const OrderSuccessScreen(),
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SearchHistoryCubit()),
        BlocProvider(create: (_) => OrdersCubit()),
      ],
      child: ScreenUtilInit(
        designSize: RoomoraApp.designSize,
        builder: (_, __) =>
            MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    ),
  );
  await tester.pumpAndSettle();
  router.push(AppRoutes.payment, extra: order);
  await tester.pumpAndSettle();

  final fields = find.byType(TextField);
  await tester.enterText(fields.at(0), '0000444477770000');
  await tester.enterText(fields.at(1), 'Alex');
  await tester.enterText(fields.at(2), '0626');
  await tester.enterText(fields.at(3), '123');
  await tester.pump();
  await tester.tap(find.text('Checkout'));
  await tester.pumpAndSettle();
  return router;
}

void main() {
  setUpAll(loadPoppins);

  testWidgets('Order success matches Figma geometry at 428x926', (
    tester,
  ) async {
    await _pump(tester);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Checkout')).center.dx, closeTo(214, 1));

    final confetti = r(_svg(AppAssets.confetti));
    expect(confetti.top, closeTo(304, 0.5));
    expect(confetti.left, closeTo(60.42, 0.5));
    expect(confetti.size.width, closeTo(307.164, 0.5));

    final badge = r(_svg(AppAssets.successBadge));
    expect(badge.center.dx, closeTo(214, 0.5));
    expect(badge.center.dy, closeTo(452.22, 0.5));
    expect(badge.width, closeTo(108.579, 0.5));

    expect(r(find.text('Order Successful!')).top, closeTo(557, 1));
    expect(
      r(find.text('You have successfully made order')).top,
      closeTo(600.71, 1),
    );

    final viewOrder = r(find.byType(FilledButton));
    expect(viewOrder.top, closeTo(752, 0.5));
    expect(viewOrder.size, const Size(380, 56));
    final backHome = r(find.byType(SecondaryButton));
    expect(backHome.top, closeTo(824, 0.5));
    expect(backHome.size, const Size(380, 56));
  });

  testWidgets('Payment Checkout → Order success; flow is replaced', (
    tester,
  ) async {
    final router = await _pumpFlow(tester);
    expect(find.byType(OrderSuccessScreen), findsOneWidget);
    expect(
      tester
          .widget<OrderSuccessScreen>(find.byType(OrderSuccessScreen))
          .order
          ?.leadProduct
          .id,
      'duplo-high-chair',
    );
    // `go` replaced the stack: nothing to pop back to (no re-submitting).
    expect(router.canPop(), isFalse);
  });

  testWidgets('Back to home and the back arrow both return Home', (
    tester,
  ) async {
    await _pumpFlow(tester);
    await tester.tap(find.text('Back to home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Header back arrow returns Home', (tester) async {
    await _pumpFlow(tester);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(PaymentMethodScreen), findsNothing);
  });

  testWidgets('Order success matches golden', (tester) async {
    await _pump(tester);
    await expectLater(
      find.byType(OrderSuccessScreen),
      matchesGoldenFile('goldens/order_success.png'),
    );
  });
}
