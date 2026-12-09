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
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:roomora/features/favorites/presentation/screens/favorites_screen.dart';
import 'package:roomora/features/favorites/presentation/widgets/product_grid.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/home/presentation/models/home_models.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/profile/presentation/cubit/user_profile_cubit.dart';
import 'package:roomora/features/profile/presentation/screens/profile_screen.dart';
import 'package:roomora/features/search/presentation/cubit/search_history_cubit.dart';

import 'helpers/fonts.dart';

Future<(GoRouter, FavoritesCubit)> _pumpApp(
  WidgetTester tester, {
  String initial = AppRoutes.favorites,
  List<Product>? liked,
}) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  final favorites = FavoritesCubit(liked ?? HomeCatalog.favoritesSeed);
  addTearDown(favorites.close);
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (_, __) => const Scaffold(body: Text('HOME')),
      ),
      GoRoute(
        path: AppRoutes.favorites,
        builder: (_, __) => const FavoritesScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.cart,
        builder: (_, __) => const Scaffold(body: Text('CART')),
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
        BlocProvider.value(value: favorites),
        BlocProvider(create: (_) => UserProfileCubit()),
        BlocProvider(create: (_) => CartCubit()),
        BlocProvider(create: (_) => OrdersCubit()),
        BlocProvider(create: (_) => SearchHistoryCubit()),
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
  return (router, favorites);
}

void main() {
  setUpAll(loadPoppins);

  test('FavoritesCubit toggles, newest first', () {
    final a = HomeCatalog.cartSeed[0], b = HomeCatalog.cartSeed[1];
    final f = FavoritesCubit()
      ..toggle(a)
      ..toggle(b);
    expect(f.state.map((p) => p.id), [b.id, a.id]);
    f.toggle(a);
    expect(f.contains(a.id), isFalse);
  });

  testWidgets('Favorites matches Figma geometry (1:9406)', (tester) async {
    await _pumpApp(tester);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Favorites')).center.dx, closeTo(214, 1));
    expect(r(find.bySemanticsLabel('Cart')).topLeft, const Offset(356, 63));

    final cards = find.byType(ProductGridCard);
    expect(r(cards.at(0)).topLeft, const Offset(24, 135));
    expect(r(cards.at(0)).width, closeTo(181.16, 0.1));
    expect(r(cards.at(1)).left, closeTo(24 + 198.84, 0.1));
    expect(r(cards.at(2)).top, closeTo(135 + 263.93, 0.1));
    expect(r(find.text('Duplo high chair')).top, closeTo(135 + 203.26, 1));
    expect(r(find.text(r'$172.00')).top, closeTo(135 + 203.26 + 21.7, 1));
    final like = r(
      find.bySemanticsLabel('Remove Duplo high chair from favorites'),
    );
    expect(like.topLeft, const Offset(24 + 137, 135 + 12));
    expect(like.width, 32);

    // Figma order, top-left to bottom-right.
    expect(
      tester
          .widgetList<ProductGridCard>(cards)
          .map((c) => c.product.name)
          .take(4),
      ['Duplo high chair', 'B2 lounge chair', 'Ox eyes chair', 'Ox duplo high'],
    );
    final nav = tester.widget<AppBottomNavBar>(find.byType(AppBottomNavBar));
    expect(nav.currentTab, AppTab.favorites);
  });

  testWidgets('Tapping a card opens its details', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Ox eyes chair'));
    await tester.pumpAndSettle();
    expect(find.text('ox-eyes-chair'), findsOneWidget);
  });

  testWidgets('Un-liking the last product shows the empty state', (
    tester,
  ) async {
    final (_, favorites) = await _pumpApp(
      tester,
      liked: HomeCatalog.favoritesSeed.take(1).toList(),
    );
    await tester.tap(
      find.bySemanticsLabel('Remove Duplo high chair from favorites'),
    );
    await tester.pumpAndSettle();
    expect(favorites.state, isEmpty);
    expect(find.text('No favorites yet'), findsOneWidget);
  });

  testWidgets('Profile heart tab and Wishlist row open Favorites; bag → Cart', (
    tester,
  ) async {
    final (router, _) = await _pumpApp(tester, initial: AppRoutes.profile);
    await tester.tap(find.bySemanticsLabel('Wishlist'));
    await tester.pumpAndSettle();
    expect(find.byType(FavoritesScreen), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Cart'));
    await tester.pumpAndSettle();
    expect(find.text('CART'), findsOneWidget);

    router.go(AppRoutes.profile);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Favorites'));
    await tester.pumpAndSettle();
    expect(find.byType(FavoritesScreen), findsOneWidget);
  });

  testWidgets('Favorites matches golden', (tester) async {
    await _pumpApp(tester);
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(FavoritesScreen),
      matchesGoldenFile('goldens/favorites.png'),
    );
  });
}
