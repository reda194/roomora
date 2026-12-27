import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/primary_button.dart';
import 'package:roomora/core/widgets/secondary_button.dart';
import 'package:roomora/features/address/presentation/cubit/address_book_cubit.dart';
import 'package:roomora/features/address/presentation/models/shipping_address.dart';
import 'package:roomora/features/address/presentation/screens/add_address_screen.dart';
import 'package:roomora/features/address/presentation/screens/addresses_screen.dart';

import 'helpers/fonts.dart';

void main() {
  group('ShippingAddress', () {
    test('full joins the optional details in reading order', () {
      const a = ShippingAddress(
        id: 'a',
        label: 'Home',
        street: 'King Fahd Rd',
        city: 'Riyadh',
        district: 'Al Olaya',
        building: '12',
        unit: '4B',
        postalCode: '12211',
      );
      expect(
        a.full,
        'King Fahd Rd, Building 12, Unit 4B, Al Olaya, Riyadh 12211',
      );
      expect(
        ShippingAddress.home.full,
        '5285 Farmland Avenue, New York City TX 88212',
      );
      expect(ShippingAddress.none.full, 'Add a delivery address');
    });
  });

  group('AddressBookCubit', () {
    test('replaces in place and removes by id', () async {
      final book = AddressBookCubit();
      final edited = ShippingAddress.home.copyWith(street: '1 New St');

      book.replace(edited);
      expect(book.state.first, edited);
      expect(book.state.first.id, 'home');

      book.remove('office');
      expect([for (final a in book.state) a.id], ['home']);
      await book.close();
    });
  });

  group('My Addresses screen', () {
    setUpAll(loadPoppins);

    late AddressBookCubit book;

    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(428, 926);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      book = AddressBookCubit();
      addTearDown(book.close);
      final router = GoRouter(
        initialLocation: AppRoutes.addresses,
        routes: [
          GoRoute(
            path: AppRoutes.addresses,
            builder: (_, __) => const AddressesScreen(),
          ),
          GoRoute(
            path: AppRoutes.addAddress,
            builder: (_, __) => const AddAddressScreen(),
          ),
          GoRoute(
            path: AppRoutes.editAddress,
            builder: (_, state) =>
                AddAddressScreen(initial: state.extra! as ShippingAddress),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        BlocProvider.value(
          value: book,
          child: ScreenUtilInit(
            designSize: RoomoraApp.designSize,
            builder: (_, __) =>
                MaterialApp.router(theme: AppTheme.light, routerConfig: router),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder field(String hint) => find.widgetWithText(TextField, hint);

    testWidgets('lists saved addresses; editing keeps the id', (tester) async {
      await pump(tester);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Office'), findsOneWidget);

      await tester.tap(find.text('Office'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Address'), findsOneWidget);
      expect(find.widgetWithText(SecondaryButton, 'Delete Address'), findsOne);

      await tester.enterText(field('Enter street address'), '77 Harbor Rd');
      await tester.ensureVisible(field('e.g. Al Olaya'));
      await tester.enterText(field('e.g. Al Olaya'), 'Downtown');
      await tester.tap(find.widgetWithText(PrimaryButton, 'Save Address'));
      await tester.pumpAndSettle();

      final office = book.state.firstWhere((a) => a.id == 'office');
      expect(office.street, '77 Harbor Rd');
      expect(office.district, 'Downtown');
      expect(find.text('77 Harbor Rd, Downtown, California'), findsOneWidget);
    });

    testWidgets('deleting asks first, then removes the address', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(SecondaryButton, 'Delete Address'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this address?'), findsOneWidget);
      await tester.tap(find.text('Delete Address').last);
      await tester.pumpAndSettle();

      expect([for (final a in book.state) a.id], ['office']);
      expect(find.text('My Addresses'), findsOneWidget);
      expect(find.text('Home'), findsNothing);
    });

    testWidgets('adding saves the optional details', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Add New Address'));
      await tester.pumpAndSettle();

      await tester.enterText(field('e.g. Home, Office'), 'Studio');
      await tester.enterText(field('Enter street address'), '9 Palm St');
      await tester.enterText(field('e.g. New York City TX 88212'), 'Jeddah');
      await tester.ensureVisible(field('e.g. Gate 2, call on arrival'));
      await tester.enterText(
        field('e.g. Gate 2, call on arrival'),
        'Ring the bell',
      );
      await tester.enterText(field('e.g. 4B'), '3');
      await tester.tap(find.widgetWithText(PrimaryButton, 'Save Address'));
      await tester.pumpAndSettle();

      final added = book.state.last;
      expect(added.label, 'Studio');
      expect(added.unit, '3');
      expect(added.deliveryNotes, 'Ring the bell');
      expect(find.text('Ring the bell'), findsOneWidget);
    });
  });
}
