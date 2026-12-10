import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_bottom_nav_bar.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/home/presentation/screens/home_screen.dart';
import 'package:roomora/features/home/presentation/widgets/category_chips.dart';
import 'package:roomora/features/home/presentation/widgets/collection_card.dart';
import 'package:roomora/features/home/presentation/widgets/featured_product_card.dart';
import 'package:roomora/features/home/presentation/widgets/home_header.dart';

import 'helpers/fonts.dart';

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  // Figma status bar (47) and home indicator (34).
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: RoomoraApp.designSize,
      builder: (_, __) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const HomeScreen(),
      ),
    ),
  );
  await tester.pump();
}

Finder _featured(String id) => find.byWidgetPredicate(
  (w) => w is FeaturedProductCard && w.product.id == id,
);

void main() {
  setUpAll(loadPoppins);

  testWidgets('Home matches Figma geometry at 428x926', (tester) async {
    await _pump(tester);
    Rect r(Finder f) => tester.getRect(f);

    // Header: avatar 70 at (24, 60); right buttons end at x 404, y 61.
    // The glass capsule around that row grows 6px (GlassAppBar.inset)
    // past it on every side.
    final header = r(find.byType(HomeHeader)).deflate(6);
    expect(header.topLeft, const Offset(24, 60));
    expect(header.right, closeTo(404, 0.5));

    expect(r(find.text('Create Your\nPerfect Home Vibe')).top, closeTo(154, 1));

    final chips = r(find.byType(CategoryChips));
    expect(chips.top, closeTo(258, 1));
    expect(chips.height, closeTo(67, 0.5));

    // Carousel: centered card at x 79, neighbours at 355 and -197.
    final center = r(_featured('elegant-armchair'));
    expect(center.left, closeTo(79, 0.5));
    expect(center.top, closeTo(341, 1));
    expect(center.size, const Size(270, 319));
    expect(r(_featured('b2-lounge-chair')).left, closeTo(355, 0.5));
    expect(r(_featured('solace-chair')).left, closeTo(-197, 0.5));

    expect(r(find.text('New collections')).top, closeTo(729, 1));
    final collection = r(find.byType(CollectionCard).first);
    expect(collection.topLeft.dx, closeTo(24, 0.5));
    expect(collection.top, closeTo(765, 1));
    expect(collection.size, const Size(284, 115));

    // Nav: 388 wide, bar 808–880, Scan rising 25.5 above.
    final nav = r(find.byType(AppBottomNavBar));
    expect(nav.width, closeTo(388, 0.5));
    expect(nav.center.dx, closeTo(214, 0.5));
    expect(nav.bottom, closeTo(880, 0.5));
    expect(nav.top, closeTo(808 - 25.5, 0.5));
  });

  testWidgets('Tapping a category selects it; the AI chip opens AI Roomora', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(428, 926);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: AppRoutes.home,
      routes: [
        GoRoute(path: AppRoutes.home, builder: (_, __) => const HomeScreen()),
        GoRoute(
          path: AppRoutes.ai,
          builder: (_, __) => const Scaffold(body: Text('AI ROOMORA')),
        ),
        GoRoute(
          path: AppRoutes.products,
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop(),
              child: const Text('LIST'),
            ),
          ),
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
    await tester.pump();
    CategoryChips chips() => tester.widget(find.byType(CategoryChips));

    expect(chips().selected, HomeCatalog.categories[1].kind); // All
    await tester.tap(find.bySemanticsLabel('Armchairs'));
    await tester.pumpAndSettle();
    // A category opens its product list; the chip stays selected.
    expect(find.text('LIST'), findsOneWidget);
    await tester.tap(find.text('LIST'));
    await tester.pumpAndSettle();
    expect(chips().selected, HomeCatalog.categories[2].kind);

    await tester.tap(find.bySemanticsLabel('AI assistant'));
    await tester.pumpAndSettle();
    expect(find.text('AI ROOMORA'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    // The AI chip is an action, not a filter: the selection is unchanged.
    expect(chips().selected, HomeCatalog.categories[2].kind);
  });

  testWidgets('Home matches golden', (tester) async {
    await _pump(tester);
    // Decode product photos so they appear in the golden.
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(HomeScreen),
      matchesGoldenFile('goldens/home.png'),
    );
  });
}
