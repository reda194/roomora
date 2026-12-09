import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/features/address/presentation/cubit/address_book_cubit.dart';
import 'package:roomora/features/address/presentation/screens/add_address_screen.dart';
import 'package:roomora/features/address/presentation/widgets/address_sheet.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/checkout/presentation/models/voucher.dart';
import 'package:roomora/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:roomora/features/checkout/presentation/widgets/voucher_sheet.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';

import 'helpers/fonts.dart';

final _duplo = HomeCatalog.newCollections.first; // $172

Future<AddressBookCubit> _pumpCheckout(WidgetTester tester) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  final book = AddressBookCubit();
  addTearDown(book.close);
  final router = GoRouter(
    initialLocation: AppRoutes.checkout,
    routes: [
      GoRoute(
        path: AppRoutes.checkout,
        builder: (_, __) => CheckoutScreen(order: CheckoutOrder.single(_duplo)),
      ),
      GoRoute(
        path: AppRoutes.addAddress,
        builder: (_, __) => const AddAddressScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: book),
        BlocProvider(create: (_) => OrdersCubit()),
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
  return book;
}

Finder _inSheet<T>(Finder f) =>
    find.descendant(of: find.byType(T), matching: f);

void main() {
  setUpAll(loadPoppins);

  group('Voucher', () {
    test('percent, amount and free-delivery discounts', () {
      final welcome = Voucher.byCode(' welcome10 ')!;
      expect(
        welcome.discountFor(subtotal: 172, delivery: 5),
        closeTo(17.2, 1e-9),
      );
      final ship = Voucher.byCode('FREESHIP')!;
      expect(ship.discountFor(subtotal: 172, delivery: 5), 5);
      expect(ship.discountFor(subtotal: 600, delivery: 0), 0);
      final save = Voucher.byCode('SAVE50')!;
      expect(save.isEligible(172), isFalse);
      expect(save.discountFor(subtotal: 172, delivery: 5), 0);
      expect(save.discountFor(subtotal: 344, delivery: 5), 50);
      expect(Voucher.byCode('NOPE'), isNull);
    });

    test('order total subtracts the discount; ineligible gives none', () {
      final order = CheckoutOrder.single(
        _duplo,
      ).withVoucher(Voucher.byCode('WELCOME10'));
      expect(order.total, closeTo(172 + 5 - 17.2, 1e-9));
      final save = CheckoutOrder.single(
        _duplo,
      ).withVoucher(Voucher.byCode('SAVE50'));
      expect(save.discount, 0);
      expect(save.withLineQuantity(_duplo.id, 2).discount, 50);
      expect(save.withVoucher(null).voucher, isNull);
    });
  });

  testWidgets('Address: pick a saved address', (tester) async {
    await _pumpCheckout(tester);
    expect(
      find.text('5285 Farmland Avenue, New York City TX 88212'),
      findsOneWidget,
    );

    await tester.tap(find.bySemanticsLabel('Address'));
    await tester.pumpAndSettle();
    expect(find.byType(AddressSheet), findsOneWidget);
    await tester.tap(_inSheet<AddressSheet>(find.text('Office')));
    await tester.pump();
    await tester.tap(find.text('Deliver Here'));
    await tester.pumpAndSettle();
    expect(find.byType(AddressSheet), findsNothing);
    expect(find.text('515 San Diego, California'), findsOneWidget);
  });

  testWidgets('Address: add a new one, then deliver there', (tester) async {
    final book = await _pumpCheckout(tester);
    await tester.tap(find.bySemanticsLabel('Address'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Add New Address'));
    await tester.pumpAndSettle();
    expect(find.byType(AddAddressScreen), findsOneWidget);

    FilledButton save() => tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Save Address'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(save().onPressed, isNull);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Studio');
    await tester.enterText(fields.at(1), '12 Park Lane');
    await tester.enterText(fields.at(2), 'Austin TX 73301');
    await tester.enterText(fields.at(3), '12'); // too short to be a phone
    await tester.pump();
    expect(save().onPressed, isNull);
    await tester.enterText(fields.at(3), '512-555-0199');
    await tester.pump();
    expect(save().onPressed, isNotNull);
    await tester.tap(find.text('Save Address'));
    await tester.pumpAndSettle();

    expect(book.state.last.label, 'Studio');
    // Back on the sheet with the new address picked.
    final card = tester.getSemantics(find.bySemanticsLabel(RegExp('^Studio')));
    expect(card.flagsCollection.isSelected, isTrue);
    await tester.tap(find.text('Deliver Here'));
    await tester.pumpAndSettle();
    expect(find.text('12 Park Lane, Austin TX 73301'), findsOneWidget);
  });

  testWidgets('Voucher: apply, typed codes, min spend, remove', (tester) async {
    await _pumpCheckout(tester);
    await tester.tap(find.bySemanticsLabel('Select voucher'));
    await tester.pumpAndSettle();
    expect(find.byType(VoucherSheet), findsOneWidget);

    // SAVE50 needs $300; the order is $172.
    final save50 = tester.getSemantics(
      find.bySemanticsLabel(RegExp('^SAVE50')),
    );
    expect(save50.flagsCollection.isEnabled, isFalse);

    // Unknown and ineligible typed codes explain why.
    await tester.enterText(find.byType(TextField), 'nope');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text("That code isn't valid"), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'save50');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.textContaining('min. spend'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp('^WELCOME10')));
    await tester.pump();
    await tester.tap(find.text('Apply Voucher'));
    await tester.pumpAndSettle();
    expect(find.text('WELCOME10 · 10% off your order'), findsOneWidget);
    expect(find.text('Discount (WELCOME10):'), findsOneWidget);
    expect(find.text(r'-$17.20'), findsOneWidget);
    expect(find.text(r'$159.80'), findsOneWidget); // 172 + 5 - 17.20

    // A typed code works too; then remove it.
    await tester.tap(find.bySemanticsLabel('Select voucher'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'freeship');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.tap(find.text('Apply Voucher'));
    await tester.pumpAndSettle();
    expect(find.text('Discount (FREESHIP):'), findsOneWidget);
    // Card price, item subtotal and (with free delivery) the total.
    expect(find.text(r'$172.00'), findsNWidgets(3));

    await tester.tap(find.bySemanticsLabel('Select voucher'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove voucher'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Discount'), findsNothing);
    expect(find.text('Select voucher'), findsOneWidget);
  });

  for (final (name, open) in [
    ('address_sheet', 'Address'),
    ('voucher_sheet', 'Select voucher'),
  ]) {
    testWidgets('$name matches golden', (tester) async {
      await _pumpCheckout(tester);
      await tester.tap(find.bySemanticsLabel(open));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    });
  }
}
