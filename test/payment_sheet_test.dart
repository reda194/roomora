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
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/home/presentation/models/home_models.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/order/presentation/screens/order_success_screen.dart';
import 'package:roomora/features/payment/presentation/screens/payment_method_screen.dart';
import 'package:roomora/features/payment/presentation/widgets/payment_method_sheet.dart';

import 'helpers/fonts.dart';

late OrdersCubit _orders;

/// Checkout (Duplo, as in Figma) with the Payment Method sheet open.
Future<GoRouter> _openSheet(WidgetTester tester) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: AppRoutes.checkout,
    initialExtra: HomeCatalog.newCollections.first,
    routes: [
      GoRoute(
        path: AppRoutes.checkout,
        builder: (_, s) =>
            CheckoutScreen(order: CheckoutOrder.single(s.extra! as Product)),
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
    ],
  );
  addTearDown(router.dispose);
  _orders = OrdersCubit();
  addTearDown(_orders.close);
  await tester.pumpWidget(
    BlocProvider.value(
      value: _orders,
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
  await tester.tap(find.bySemanticsLabel('Select Payment method'));
  await tester.pumpAndSettle();
  return router;
}

Finder _card(String title) => find.byWidgetPredicate(
  (w) => w is Semantics && (w.properties.label?.startsWith('$title,') ?? false),
);

bool _isSelected(WidgetTester tester, String title) =>
    tester.widget<Semantics>(_card(title)).properties.selected ?? false;

void main() {
  setUpAll(loadPoppins);

  testWidgets('Payment sheet matches Figma geometry at 428x926', (
    tester,
  ) async {
    await _openSheet(tester);
    Rect r(Finder f) => tester.getRect(f);

    final sheet = r(find.byType(PaymentMethodSheet));
    expect(sheet.top, closeTo(488, 1.5));
    expect(sheet.bottom, 926);
    expect(r(find.text('Payment Method')).top, closeTo(526, 1.5));

    final paypal = r(_card('PayPal'));
    final mastercard = r(_card('Mastercard'));
    expect(paypal, Rect.fromLTWH(24, paypal.top, 380, 78));
    expect(paypal.top, closeTo(564, 1.5));
    expect(mastercard.top, closeTo(658, 1.5));

    expect(
      r(find.bySemanticsLabel('Add Payment Method')).top,
      closeTo(752, 1.5),
    );
    final checkout = r(
      find.descendant(
        of: find.byType(PaymentMethodSheet),
        matching: find.byType(FilledButton),
      ),
    );
    expect(checkout.top, closeTo(824, 0.5));
    expect(checkout.size, const Size(380, 56));

    // Checked box: 20px tick at x 24 + 340 + 2, y 658 + 27 + 2.
    final tick = r(
      find.byWidgetPredicate(
        (w) =>
            w is SvgPicture &&
            w.bytesLoader.toString().contains(AppAssets.checkboxChecked),
      ),
    );
    expect(tick.topLeft.dx, closeTo(366, 0.5));
    expect(tick.top, closeTo(687, 1.5));
  });

  testWidgets('Mastercard is selected by default; tapping PayPal selects it', (
    tester,
  ) async {
    await _openSheet(tester);
    expect(_isSelected(tester, 'Mastercard'), isTrue);
    expect(_isSelected(tester, 'PayPal'), isFalse);

    await tester.tap(_card('PayPal'));
    await tester.pump();
    expect(_isSelected(tester, 'PayPal'), isTrue);
    expect(_isSelected(tester, 'Mastercard'), isFalse);
  });

  testWidgets('Sheet Checkout places the order (flow replaced)', (
    tester,
  ) async {
    final router = await _openSheet(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(PaymentMethodSheet),
        matching: find.text('Checkout'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(OrderSuccessScreen), findsOneWidget);
    expect(router.canPop(), isFalse);
    // The placed order is recorded for Order history.
    expect(_orders.state.single.order.leadProduct.id, 'duplo-high-chair');
    expect(_orders.withStatus(OrderStatus.inProgress), hasLength(1));
  });

  testWidgets('Dragging the sheet down dismisses it', (tester) async {
    await _openSheet(tester);
    await tester.drag(find.text('Payment Method'), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.byType(PaymentMethodSheet), findsNothing);
    expect(find.byType(CheckoutScreen), findsOneWidget);
  });

  testWidgets('A small drag springs back', (tester) async {
    await _openSheet(tester);
    await tester.drag(find.text('Payment Method'), const Offset(0, 40));
    await tester.pumpAndSettle();
    expect(find.byType(PaymentMethodSheet), findsOneWidget);
    expect(
      tester.getRect(find.byType(PaymentMethodSheet)).top,
      closeTo(488, 1.5),
    );
  });

  testWidgets('Payment sheet over Checkout matches golden', (tester) async {
    await _openSheet(tester);
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/payment_sheet.png'),
    );
  });
}
