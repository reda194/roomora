import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/core/widgets/app_bottom_nav_bar.dart';
import 'package:roomora/core/widgets/primary_button.dart';
import 'package:roomora/core/widgets/quantity_stepper.dart';
import 'package:roomora/core/widgets/segmented_tabs.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/cart/presentation/widgets/cart_item_card.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/order/presentation/screens/order_history_screen.dart';
import 'package:roomora/features/order/presentation/screens/order_success_screen.dart';
import 'package:roomora/features/profile/presentation/cubit/user_profile_cubit.dart';
import 'package:roomora/features/profile/presentation/screens/profile_screen.dart';

import 'helpers/fonts.dart';

final _duplo = CheckoutOrder(product: HomeCatalog.newCollections.first);
final _oxEyes = CheckoutOrder(product: HomeCatalog.cartSeed[3], quantity: 2);
final _oxDuplo = CheckoutOrder(product: HomeCatalog.cartSeed[4]);

/// Figma 1:10267: three completed orders, newest (Duplo) first.
OrdersCubit _completedThree() {
  final orders = OrdersCubit()
    ..place(_oxDuplo)
    ..place(CheckoutOrder(product: _oxEyes.product))
    ..place(_duplo);
  for (final o in orders.state) {
    orders.markCompleted(o.id);
  }
  return orders;
}

Future<(GoRouter, OrdersCubit)> _pumpApp(
  WidgetTester tester, {
  String initial = AppRoutes.orderHistory,
  OrderStatus initialStatus = OrderStatus.inProgress,
  OrdersCubit? orders,
}) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  final cubit = orders ?? OrdersCubit();
  addTearDown(cubit.close);
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: AppRoutes.orderHistory,
        builder: (_, __) => OrderHistoryScreen(initialStatus: initialStatus),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.orderSuccess,
        builder: (_, __) => const OrderSuccessScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: cubit),
        BlocProvider(create: (_) => UserProfileCubit()),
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
  return (router, cubit);
}

void main() {
  setUpAll(loadPoppins);

  group('OrdersCubit', () {
    test('place adds newest first as in-progress; markCompleted moves it', () {
      final orders = OrdersCubit();
      final a = orders.place(_duplo);
      final b = orders.place(_oxEyes);
      expect(orders.state.map((o) => o.id), [b.id, a.id]);
      expect(orders.withStatus(OrderStatus.inProgress).length, 2);
      expect(orders.withStatus(OrderStatus.completed), isEmpty);

      orders.markCompleted(a.id);
      expect(orders.withStatus(OrderStatus.completed).single.id, a.id);
      expect(orders.withStatus(OrderStatus.inProgress).single.id, b.id);
    });
  });

  testWidgets('Empty "Order completed" matches Figma geometry (1:10218)', (
    tester,
  ) async {
    await _pumpApp(tester, initialStatus: OrderStatus.completed);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('History')).center.dx, closeTo(214, 1));
    expect(r(find.byType(SegmentedTabs)).topLeft, const Offset(24, 135));
    expect(
      tester.widget<SegmentedTabs>(find.byType(SegmentedTabs)).selectedIndex,
      1,
    );
    expect(r(find.text('List your order')).top, closeTo(204, 1.5));
    expect(r(find.text('Oops there is no Product!')).top, closeTo(435, 1.5));
    expect(
      r(find.text('Oops there is no Product!')).center.dx,
      closeTo(214, 1),
    );
    expect(
      r(find.text('The product you are looking for is not available')).top,
      closeTo(469, 1.5),
    );
    final nav = tester.widget<AppBottomNavBar>(find.byType(AppBottomNavBar));
    expect(nav.currentTab, AppTab.bag);
  });

  testWidgets('Placed orders show under "Track your order" as read-only', (
    tester,
  ) async {
    final orders = OrdersCubit()
      ..place(_duplo)
      ..place(_oxEyes);
    final (_, cubit) = await _pumpApp(tester, orders: orders);

    final cards = find.byType(CartItemCard);
    expect(cards, findsNWidgets(2));
    // Figma shows the stepper pill, but a placed order can't be edited.
    final steppers = tester.widgetList<QuantityStepper>(
      find.byType(QuantityStepper),
    );
    expect(steppers.map((s) => s.readOnly), [true, true]);
    expect(steppers.map((s) => s.value), [2, 1]);
    expect(find.bySemanticsLabel('Increase quantity'), findsNothing);
    expect(find.bySemanticsLabel('Decrease quantity'), findsNothing);
    expect(find.text('Oops there is no Product!'), findsNothing);

    // Completing one moves it to the other tab.
    cubit.markCompleted(cubit.state.last.id);
    await tester.pumpAndSettle();
    expect(find.byType(CartItemCard), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Order completed'));
    await tester.pumpAndSettle();
    expect(find.text('Duplo high chair'), findsOneWidget);
  });

  testWidgets('Completed list matches Figma geometry (1:10267)', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      initialStatus: OrderStatus.completed,
      orders: _completedThree(),
    );
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.text('List your order')).top, closeTo(204, 1.5));
    final cards = find.byType(CartItemCard);
    expect(cards, findsNWidgets(3));
    expect(r(cards.at(0)), const Rect.fromLTWH(24, 248, 380, 115));
    expect(r(cards.at(1)).top, 379);
    expect(r(cards.at(2)).top, 510);
    expect(
      [
        for (final name in [
          'Duplo high chair',
          'Ox eyes chair',
          'Ox duplo high',
        ])
          r(find.text(name)).top,
      ],
      [closeTo(248 + 27, 1.5), closeTo(379 + 27, 1.5), closeTo(510 + 27, 1.5)],
    );
    expect(find.text(r'$172.00'), findsOneWidget);
    expect(find.text(r'$160.00'), findsOneWidget);
    expect(find.text(r'$175.00'), findsOneWidget);
    // Stepper pill at x 287 / y 75 inside the first card.
    final pill = r(find.byType(QuantityStepper).first);
    expect(pill.left, closeTo(24 + 287, 1.5));
    expect(pill.top, closeTo(248 + 75, 1.5));
  });

  testWidgets('Completed list matches golden', (tester) async {
    await _pumpApp(
      tester,
      initialStatus: OrderStatus.completed,
      orders: _completedThree(),
    );
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(OrderHistoryScreen),
      matchesGoldenFile('goldens/order_history_list.png'),
    );
  });

  group('Track your order (1:10390 → 1:10464)', () {
    Future<void> pumpOne(WidgetTester tester) =>
        _pumpApp(tester, orders: OrdersCubit()..place(_oxDuplo));

    FilledButton trackNow(WidgetTester tester) => tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Track Now'),
        matching: find.byType(FilledButton),
      ),
    );

    testWidgets('Geometry; Track Now disabled until an order is picked', (
      tester,
    ) async {
      await pumpOne(tester);
      Rect r(Finder f) => tester.getRect(f);

      expect(
        tester.widget<SegmentedTabs>(find.byType(SegmentedTabs)).selectedIndex,
        0,
      );
      expect(
        r(find.byType(CartItemCard)),
        const Rect.fromLTWH(24, 248, 380, 115),
      );
      expect(
        r(find.byType(PrimaryButton)),
        const Rect.fromLTWH(24, 379, 380, 56),
      );
      expect(trackNow(tester).onPressed, isNull);

      // Picking the order enables the button (1:10464); tapping again unpicks.
      await tester.tap(find.text('Ox duplo high'));
      await tester.pump();
      expect(trackNow(tester).onPressed, isNotNull);
      // A single order is unambiguous, so no outline (as in Figma).
      expect(
        tester.widget<CartItemCard>(find.byType(CartItemCard)).selected,
        isFalse,
      );
      await tester.tap(find.text('Ox duplo high'));
      await tester.pump();
      expect(trackNow(tester).onPressed, isNull);
    });

    testWidgets('Several orders: the picked one is outlined; tabs reset it', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        orders: OrdersCubit()
          ..place(_oxDuplo)
          ..place(_duplo),
      );
      await tester.tap(find.text('Ox duplo high'));
      await tester.pump();
      final cards = tester
          .widgetList<CartItemCard>(find.byType(CartItemCard))
          .toList();
      expect(cards.map((c) => c.selected), [false, true]);
      expect(trackNow(tester).onPressed, isNotNull);

      // "Order completed" has no Track Now; coming back clears the pick.
      await tester.tap(find.bySemanticsLabel('Order completed'));
      await tester.pumpAndSettle();
      expect(find.text('Track Now'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Track your order'));
      await tester.pumpAndSettle();
      expect(trackNow(tester).onPressed, isNull);
    });

    for (final picked in [false, true]) {
      testWidgets('matches golden (${picked ? '1:10464' : '1:10390'})', (
        tester,
      ) async {
        await pumpOne(tester);
        if (picked) {
          await tester.tap(find.text('Ox duplo high'));
          await tester.pump();
        }
        await tester.runAsync(() async {
          for (final e in find.byType(Image).evaluate()) {
            await precacheImage((e.widget as Image).image, e);
          }
        });
        await tester.pump();
        await expectLater(
          find.byType(OrderHistoryScreen),
          matchesGoldenFile(
            'goldens/order_track_${picked ? 'picked' : 'idle'}.png',
          ),
        );
      });
    }
  });

  testWidgets('Profile "Your order" and "View Order" open History', (
    tester,
  ) async {
    final (router, _) = await _pumpApp(tester, initial: AppRoutes.profile);
    await tester.tap(find.bySemanticsLabel('Your order'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderHistoryScreen), findsOneWidget);

    router.go(AppRoutes.orderSuccess);
    await tester.pumpAndSettle();
    await tester.tap(find.text('View Order'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderHistoryScreen), findsOneWidget);
  });

  testWidgets('Empty "Order completed" matches golden', (tester) async {
    await _pumpApp(tester, initialStatus: OrderStatus.completed);
    await expectLater(
      find.byType(OrderHistoryScreen),
      matchesGoldenFile('goldens/order_history_empty.png'),
    );
  });
}
