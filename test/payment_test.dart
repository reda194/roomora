import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/core/widgets/app_text_field.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/home/presentation/models/home_models.dart';
import 'package:roomora/features/payment/presentation/models/payment_card.dart';
import 'package:roomora/features/payment/presentation/screens/payment_method_screen.dart';
import 'package:roomora/features/payment/presentation/widgets/payment_method_sheet.dart';

import 'helpers/fonts.dart';

/// Figma's sample expiry is 06/26, so pin "today" before it.
final _jan2026 = DateTime(2026, 1, 15);

TextEditingValue _fmt(TextInputFormatter f, String oldText, String newText) =>
    f.formatEditUpdate(
      TextEditingValue(text: oldText),
      TextEditingValue(text: newText),
    );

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
        home: PaymentMethodScreen(now: _jan2026),
      ),
    ),
  );
  await tester.pump();
}

Finder _field(int i) => find.byType(TextField).at(i);

/// Figma filled state (1:9034).
Future<void> _fillFigmaSample(WidgetTester tester) async {
  await tester.enterText(_field(0), '0000444477770000');
  await tester.enterText(_field(1), 'Alex');
  await tester.enterText(_field(2), '0626');
  await tester.enterText(_field(3), '123');
  await tester.pump();
}

void main() {
  setUpAll(loadPoppins);

  group('Formatters', () {
    test('card number: digits only, grouped in fours, max 19', () {
      const f = CardNumberInputFormatter();
      expect(_fmt(f, '', '0000444477770000').text, '0000 4444 7777 0000');
      expect(_fmt(f, '', '12a3-4 5').text, '1234 5');
      expect(
        _fmt(f, '', '1' * 25).text.replaceAll(' ', '').length,
        PaymentCard.maxDigits,
      );
    });

    test('expiry: inserts the slash; backspace over it drops a digit', () {
      const f = ExpiryDateInputFormatter();
      expect(_fmt(f, '', '0626').text, '06/26');
      expect(_fmt(f, '0', '06').text, '06/');
      expect(_fmt(f, '06/', '06').text, '0');
      expect(_fmt(f, '', '062712').text, '06/27');
    });
  });

  group('PaymentCard validation', () {
    PaymentCard card({
      String number = '0000444477770000',
      String expiry = '06/26',
      String cvv = '123',
    }) => PaymentCard(
      number: number,
      holderName: 'Alex',
      expiry: expiry,
      cvv: cvv,
    );

    test('Figma sample is valid before its expiry', () {
      expect(card().isValid(now: _jan2026), isTrue);
      expect(card().isValid(now: DateTime(2026, 6, 30)), isTrue);
      expect(card().isValid(now: DateTime(2026, 7, 1)), isFalse);
    });

    test('rejects bad month, short number, bad CVV', () {
      expect(card(expiry: '13/27').isExpiryValid(now: _jan2026), isFalse);
      expect(card(number: '1234').isNumberValid, isFalse);
      expect(card(cvv: '12').isCvvValid, isFalse);
      expect(card(cvv: '1234').isCvvValid, isTrue);
    });
  });

  testWidgets('Payment matches Figma geometry at 428x926', (tester) async {
    await _pump(tester);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Payment Method')).center.dx, closeTo(214, 1));
    for (final (label, top, fieldTop, i) in [
      ('Card Number', 135.0, 173.0, 0),
      ('Card Holder Name', 239.0, 277.0, 1),
      ('Expired', 343.0, 381.0, 2),
      ('CVV Code', 447.0, 485.0, 3),
    ]) {
      expect(r(find.text(label)).top, closeTo(top, 1), reason: label);
      final field = r(find.byType(AppTextField).at(i));
      expect(field.top, closeTo(fieldTop, 1), reason: label);
      expect(field.size, const Size(380, 50));
    }
    final button = r(find.byType(FilledButton));
    expect(button.top, closeTo(824, 0.5));
    expect(button.size, const Size(380, 56));
  });

  testWidgets('Checkout enables only when every field is valid', (
    tester,
  ) async {
    await _pump(tester);
    FilledButton button() => tester.widget(find.byType(FilledButton));
    expect(button().onPressed, isNull);

    await _fillFigmaSample(tester);
    expect(find.text('0000 4444 7777 0000'), findsOneWidget);
    expect(find.text('06/26'), findsOneWidget);
    expect(button().onPressed, isNotNull);

    await tester.enterText(_field(3), '12'); // CVV too short
    await tester.pump();
    expect(button().onPressed, isNull);
  });

  testWidgets('Checkout → sheet → "Add Payment Method" opens the card form', (
    tester,
  ) async {
    _setFigmaView(tester);
    final product = HomeCatalog.newCollections.first;
    final router = GoRouter(
      initialLocation: AppRoutes.checkout,
      initialExtra: product,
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
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: RoomoraApp.designSize,
        builder: (_, __) =>
            MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Increase quantity'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Select Payment method'));
    await tester.pumpAndSettle();
    expect(find.byType(PaymentMethodSheet), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Add Payment Method'));
    await tester.pumpAndSettle();
    final screen = tester.widget<PaymentMethodScreen>(
      find.byType(PaymentMethodScreen),
    );
    expect(screen.order?.itemCount, 2); // order is passed along

    // Checkout's own button opens the same sheet.
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Checkout'));
    await tester.pumpAndSettle();
    expect(find.byType(PaymentMethodSheet), findsOneWidget);
  });

  testWidgets('Payment empty & filled states match goldens', (tester) async {
    await _pump(tester);
    await expectLater(
      find.byType(PaymentMethodScreen),
      matchesGoldenFile('goldens/payment_empty.png'),
    );
    await _fillFigmaSample(tester);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PaymentMethodScreen),
      matchesGoldenFile('goldens/payment_filled.png'),
    );
  });
}
