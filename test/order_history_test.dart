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
    expect(find.byType(QuantityStepper), findsNothing);
    expect(find.text('Qty 2'), findsOneWidget);
    expect(find.text('Oops there is no Product!'), findsNothing);

    // Completing one moves it to the other tab.
    cubit.markCompleted(cubit.state.last.id);
    await tester.pumpAndSettle();
    expect(find.byType(CartItemCard), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Order completed'));
    await tester.pumpAndSettle();
    expect(find.text('Duplo high chair'), findsOneWidget);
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
