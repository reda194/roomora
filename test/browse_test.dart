import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/core/widgets/app_switch.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:roomora/features/favorites/presentation/screens/product_list_screen.dart';
import 'package:roomora/features/favorites/presentation/widgets/product_grid.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/home/presentation/models/home_models.dart';
import 'package:roomora/features/home/presentation/screens/home_screen.dart';
import 'package:roomora/features/home/presentation/widgets/category_chips.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/profile/presentation/cubit/notification_prefs_cubit.dart';
import 'package:roomora/features/profile/presentation/cubit/user_profile_cubit.dart';
import 'package:roomora/features/profile/presentation/screens/notification_prefs_screen.dart';
import 'package:roomora/features/profile/presentation/screens/profile_screen.dart';
import 'package:roomora/features/search/presentation/cubit/search_history_cubit.dart';
import 'package:roomora/features/search/presentation/screens/search_screen.dart';

import 'helpers/fonts.dart';

late NotificationPrefsCubit _prefs;

Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  required String initial,
}) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  _prefs = NotificationPrefsCubit();
  addTearDown(_prefs.close);
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: AppRoutes.home, builder: (_, __) => const HomeScreen()),
      GoRoute(path: AppRoutes.search, builder: (_, __) => const SearchScreen()),
      GoRoute(
        path: AppRoutes.products,
        builder: (_, s) => ProductListScreen(args: s.extra! as ProductListArgs),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.notificationPrefs,
        builder: (_, __) => const NotificationPrefsScreen(),
      ),
      GoRoute(
        path: AppRoutes.productDetails,
        builder: (_, s) => Scaffold(body: Text((s.extra! as Product).id)),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _prefs),
        BlocProvider(create: (_) => FavoritesCubit(HomeCatalog.favoritesSeed)),
        BlocProvider(create: (_) => CartCubit()),
        BlocProvider(create: (_) => OrdersCubit()),
        BlocProvider(create: (_) => SearchHistoryCubit()),
        BlocProvider(create: (_) => UserProfileCubit()),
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

ProductListArgs _listArgs(WidgetTester tester) =>
    tester.widget<ProductListScreen>(find.byType(ProductListScreen)).args;

void main() {
  setUpAll(loadPoppins);

  group('HomeCatalog queries', () {
    test('all is unique; search, category and price filters', () {
      final all = HomeCatalog.all;
      expect(all.map((p) => p.id).toSet().length, all.length);
      expect(all.length, 9);
      expect(HomeCatalog.search('OX').map((p) => p.name), [
        'Ox eyes chair',
        'Ox duplo high',
      ]);
      expect(HomeCatalog.search('lounge chair').length, 2);
      expect(HomeCatalog.search('  '), isEmpty);
      expect(HomeCatalog.inCategory(CategoryKind.armchair).length, 9);
      expect(HomeCatalog.inCategory(CategoryKind.stool), isEmpty);
      expect(HomeCatalog.priced(100, 150).every((p) => p.price <= 150), isTrue);
      // Filter sheet: tags narrow by category; none selected = any.
      expect(HomeCatalog.filtered(min: 0, max: 600).length, 9);
      expect(
        HomeCatalog.filtered(min: 0, max: 600, categories: {'Stools'}),
        isEmpty,
      );
      final mid = HomeCatalog.filtered(
        min: 100,
        max: 200,
        categories: {'Armchairs', 'Desks'},
      );
      expect(mid, isNotEmpty);
      expect(mid.every((p) => p.price >= 100 && p.price <= 200), isTrue);
    });
  });

  testWidgets('Search submits to a results list; no match explains', (
    tester,
  ) async {
    final router = await _pumpApp(tester, initial: AppRoutes.search);
    await tester.enterText(find.byType(TextField), 'ox');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('“ox”'), findsOneWidget);
    expect(find.text('2 items'), findsOneWidget);
    expect(find.byType(ProductGridCard), findsNWidgets(2));
    await tester.tap(find.text('Ox eyes chair'));
    await tester.pumpAndSettle();
    expect(find.text('ox-eyes-chair'), findsOneWidget);

    router.go(AppRoutes.search);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'lamp');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.textContaining('No results for “lamp”'), findsOneWidget);
  });

  testWidgets('Home: See all, category chips and Filter open lists', (
    tester,
  ) async {
    await _pumpApp(tester, initial: AppRoutes.home);
    await tester.scrollUntilVisible(
      find.text('See All'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('See All'));
    await tester.pumpAndSettle();
    expect(_listArgs(tester).title, 'All products');
    expect(find.text('9 items'), findsOneWidget);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();

    // A chip with no products: empty message; the chip stays selected.
    await tester.dragUntilVisible(
      find.bySemanticsLabel('Stools'),
      find.byType(CategoryChips),
      const Offset(-80, 0),
    );
    await tester.tap(find.bySemanticsLabel('Stools'));
    await tester.pumpAndSettle();
    expect(find.text('No stools yet — check back soon.'), findsOneWidget);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(
      tester.widget<CategoryChips>(find.byType(CategoryChips)).selected,
      CategoryKind.stool,
    );

    // "All" twice opens the Filter sheet; applying lists the price range.
    await tester.dragUntilVisible(
      find.bySemanticsLabel('All'),
      find.byType(CategoryChips),
      const Offset(80, 0),
    );
    await tester.tap(find.bySemanticsLabel('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Filter'));
    await tester.pumpAndSettle();
    final args = _listArgs(tester);
    expect(args.title, 'Filtered results');
    expect(args.subtitle, endsWith(r'$100 – $500'));
    expect(
      args.products.every((p) => p.price >= 100 && p.price <= 500),
      isTrue,
    );
  });

  testWidgets('Notification preferences: from Profile; toggles stick', (
    tester,
  ) async {
    await _pumpApp(tester, initial: AppRoutes.profile);
    await tester.tap(find.bySemanticsLabel('Notifications Preferences'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationPrefsScreen), findsOneWidget);
    expect(
      find.byType(AppSwitch),
      findsNWidgets(NotificationTopic.values.length),
    );
    expect(_prefs.isOn(NotificationTopic.email), isFalse);
    await tester.tap(find.text('Email notifications'));
    await tester.pump();
    expect(_prefs.isOn(NotificationTopic.email), isTrue);
    await tester.tap(find.text('Deals & promotions'));
    await tester.pump();
    expect(_prefs.isOn(NotificationTopic.promotions), isFalse);
  });

  testWidgets('Goldens: product list and notifications', (tester) async {
    final router = await _pumpApp(tester, initial: AppRoutes.notificationPrefs);
    await expectLater(
      find.byType(NotificationPrefsScreen),
      matchesGoldenFile('goldens/notification_prefs.png'),
    );
    router.go(
      AppRoutes.products,
      extra: ProductListArgs(title: 'Armchairs', products: HomeCatalog.all),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(ProductListScreen),
      matchesGoldenFile('goldens/product_list.png'),
    );
  });
}
