import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/core/widgets/quantity_stepper.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/home/presentation/models/home_models.dart';
import 'package:roomora/features/product/presentation/screens/product_details_screen.dart';

import 'helpers/fonts.dart';

final _duplo = HomeCatalog.newCollections.first; // $172, the Figma product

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
      builder: (_, __) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: CheckoutScreen(order: CheckoutOrder.single(_duplo)),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(loadPoppins);

  group('CheckoutOrder', () {
    test('derives subtotal and total from price x quantity + delivery', () {
      final order = CheckoutOrder.single(_duplo, quantity: 2);
      expect(order.subtotal, 344);
      expect(order.deliveryFee, 5);
      expect(order.total, 349);
    });

    test('delivery is free from \$500 (Cart "FREE" vs Checkout "\$5")', () {
      expect(CheckoutOrder.single(_duplo, quantity: 2).deliveryFee, 5);
      expect(CheckoutOrder.single(_duplo, quantity: 3).deliveryFee, 0);
      expect(CheckoutOrder.single(_duplo, quantity: 3).total, 516);
    });

    test('line quantity is clamped to 1…99', () {
      final line = OrderLine(product: _duplo);
      expect(line.canDecrease, isFalse);
      expect(line.withQuantity(0).quantity, 1);
      expect(line.withQuantity(500).quantity, OrderLine.maxQuantity);
      expect(line.withQuantity(99).canIncrease, isFalse);
    });

    test('multi-line totals and per-line quantity updates', () {
      final order = CheckoutOrder(
        lines: [
          OrderLine(product: _duplo),
          OrderLine(product: HomeCatalog.cartSeed[3], quantity: 2),
        ],
      );
      expect(order.itemCount, 3);
      expect(order.subtotal, 172 + 320);
      final more = order.withLineQuantity(_duplo.id, 2);
      expect(more.subtotal, 344 + 320);
      expect(more.deliveryFee, 0);
    });
  });

  testWidgets('Checkout matches Figma geometry at 428x926', (tester) async {
    await _pump(tester);
    Rect r(Finder f) => tester.getRect(f);
    double top(String text) => r(find.text(text)).top;

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Checkout').first).center.dx, closeTo(214, 1));

    // Item card 380x115 at (24, 135); stepper bottom-right.
    final card = r(
      find
          .ancestor(
            of: find.byType(QuantityStepper),
            matching: find.byType(Container),
          )
          .last,
    );
    expect(card, const Rect.fromLTWH(24, 135, 380, 115));
    final stepper = r(find.byType(QuantityStepper));
    expect(stepper.top, closeTo(210, 1)); // Figma y 75 in the card
    expect(stepper.left, closeTo(24 + 287, 1));

    expect(top('Address'), closeTo(300, 1.5));
    expect(top(CheckoutScreen.sampleAddress), closeTo(354, 1.5));
    expect(top('Payment method'), closeTo(426, 1.5));
    expect(
      r(find.bySemanticsLabel('Select Payment method')).top,
      closeTo(464, 1.5),
    );
    expect(top('Promo/voucher'), closeTo(530, 1.5));
    expect(r(find.bySemanticsLabel('Select voucher')).top, closeTo(568, 1.5));
    expect(top('SubTotal'), closeTo(652, 1.5));
    expect(top('Item (1x):'), closeTo(703, 1.5));
    expect(top('Delivery:'), closeTo(738, 1.5));
    expect(top('Order total'), closeTo(789, 1.5));
    expect(r(find.text(r'$177.00')).right, closeTo(404, 0.5));

    final button = r(find.byType(FilledButton));
    expect(button.top, closeTo(824, 1));
    expect(button.size, const Size(380, 56));
  });

  testWidgets('Quantity stepper updates the summary', (tester) async {
    await _pump(tester);
    expect(find.text(r'$172.00'), findsNWidgets(2)); // card + item row
    expect(find.text(r'$177.00'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Increase quantity'));
    await tester.pump();
    expect(find.text('Item (2x):'), findsOneWidget);
    expect(find.text(r'$344.00'), findsOneWidget);
    expect(find.text(r'$349.00'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Decrease quantity'));
    await tester.pump();
    expect(find.text('Item (1x):'), findsOneWidget);
    // At 1 the minus button is disabled.
    await tester.tap(find.bySemanticsLabel('Decrease quantity'));
    await tester.pump();
    expect(find.text('Item (1x):'), findsOneWidget);
  });

  testWidgets('Details "Add to Cart" opens Checkout; back returns', (
    tester,
  ) async {
    _setFigmaView(tester);
    final router = GoRouter(
      initialLocation: AppRoutes.productDetails,
      initialExtra: _duplo,
      routes: [
        GoRoute(
          path: AppRoutes.productDetails,
          builder: (_, s) => ProductDetailsScreen(product: s.extra! as Product),
        ),
        GoRoute(
          path: AppRoutes.checkout,
          builder: (_, s) =>
              CheckoutScreen(order: CheckoutOrder.single(s.extra! as Product)),
        ),
      ],
    );
    addTearDown(router.dispose);
    final cart = CartCubit();
    addTearDown(cart.close);
    await tester.pumpWidget(
      BlocProvider.value(
        value: cart,
        child: ScreenUtilInit(
          designSize: RoomoraApp.designSize,
          builder: (_, __) =>
              MaterialApp.router(theme: AppTheme.light, routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add to Cart'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckoutScreen), findsOneWidget);
    expect(find.text('Duplo high chair'), findsOneWidget);
    // "Add to Cart" really adds the product to the cart.
    expect(cart.itemFor(_duplo.id)?.quantity, 1);

    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailsScreen), findsOneWidget);
  });

  testWidgets('Checkout matches golden', (tester) async {
    await _pump(tester);
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(CheckoutScreen),
      matchesGoldenFile('goldens/checkout.png'),
    );
  });

  testWidgets('On a shorter phone the total and CTA stay fully visible', (
    tester,
  ) async {
    // iPhone 17 Pro: 402x874 with a 62pt status bar.
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 62, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: RoomoraApp.designSize,
        builder: (_, __) => MaterialApp(
          theme: AppTheme.light,
          home: CheckoutScreen(order: CheckoutOrder.single(_duplo)),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    final total = tester.getRect(find.text('Order total'));
    final button = tester.getRect(find.byType(FilledButton));
    expect(total.bottom, lessThanOrEqualTo(button.top));
    expect(button.bottom, lessThanOrEqualTo(874 - 34));
    expect(find.text('Order total').hitTestable(), findsOneWidget);
    // Nothing in the scrolling part is hidden behind the pinned summary.
    final voucher = tester.getRect(find.bySemanticsLabel('Select voucher'));
    expect(
      voucher.bottom,
      lessThanOrEqualTo(tester.getRect(find.text('SubTotal')).top),
    );
  });
}
