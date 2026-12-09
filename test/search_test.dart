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
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/core/widgets/app_search_field.dart';
import 'package:roomora/features/home/presentation/screens/home_screen.dart';
import 'package:roomora/features/search/presentation/cubit/search_history_cubit.dart';
import 'package:roomora/features/search/presentation/screens/search_screen.dart';

import 'helpers/fonts.dart';

void _setFigmaView(WidgetTester tester) {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
}

Future<SearchHistoryCubit> _pump(
  WidgetTester tester, {
  List<String> history = SearchHistoryCubit.seed,
}) async {
  _setFigmaView(tester);
  final cubit = SearchHistoryCubit(history);
  addTearDown(cubit.close);
  await tester.pumpWidget(
    BlocProvider.value(
      value: cubit,
      child: ScreenUtilInit(
        designSize: RoomoraApp.designSize,
        builder: (_, __) => MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          routerConfig: GoRouter(
            routes: [
              GoRoute(path: '/', builder: (_, __) => const SearchScreen()),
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
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

Finder _removeFor(String term) => find.bySemanticsLabel('Remove $term');

void main() {
  setUpAll(loadPoppins);

  group('SearchHistoryCubit', () {
    test('add moves a term to the top without duplicates', () {
      final c = SearchHistoryCubit(['a', 'b', 'c']);
      c.add('  C ');
      expect(c.state, ['C', 'a', 'b']);
      c.add('');
      expect(c.state, ['C', 'a', 'b']);
    });

    test('remove, clear and capacity', () {
      final c = SearchHistoryCubit(['a', 'b']);
      c.remove('a');
      expect(c.state, ['b']);
      c.clear();
      expect(c.state, isEmpty);
      for (var i = 0; i < 30; i++) {
        c.add('t$i');
      }
      expect(c.state.length, SearchHistoryCubit.capacity);
      expect(c.state.first, 't29');
    });
  });

  testWidgets('Search matches Figma geometry at 428x926', (tester) async {
    await _pump(tester);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Search')).center.dx, closeTo(214, 1));

    final field = r(find.byType(AppSearchField));
    expect(field.topLeft, const Offset(24, 135));
    expect(field.size, const Size(358, 50));

    expect(r(find.text('Recent Search')).top, closeTo(201, 1.5));
    final removeAll = r(find.text('Remove all'));
    expect(removeAll.right, closeTo(404, 0.5));
    expect(removeAll.top, closeTo(204, 1.5));

    for (final (term, top) in [
      ('Superstar Shoes', 242.0),
      ('Reusable Tote Bag (Medium)', 298.0),
      ('Adibreak Pants', 354.0),
    ]) {
      final x = r(_removeFor(term));
      expect(x.top, closeTo(top, 1.5), reason: term);
      expect(x.right, closeTo(404, 0.5));
      expect(r(find.text(term)).left, closeTo(56, 0.5));
    }

    final dividers = find.byWidgetPredicate(
      (w) =>
          w is SvgPicture &&
          w.bytesLoader.toString().contains(AppAssets.listDivider),
    );
    expect(dividers, findsNWidgets(2));
    expect(r(dividers.at(0)).top, closeTo(282, 1.5));
    expect(r(dividers.at(1)).top, closeTo(338, 1.5));

    expect(r(find.text('View all search history (10)')).top, closeTo(394, 1.5));
  });

  testWidgets('Removing a row shifts the list and updates the count', (
    tester,
  ) async {
    final cubit = await _pump(tester);
    await tester.tap(_removeFor('Reusable Tote Bag (Medium)'));
    await tester.pump();
    expect(find.text('Reusable Tote Bag (Medium)'), findsNothing);
    expect(find.text('Elegant Armchair'), findsOneWidget); // 4th moves up
    expect(find.text('View all search history (9)'), findsOneWidget);
    expect(cubit.state.length, 9);
  });

  testWidgets('View all expands; Remove all hides the section', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('View all search history (10)'));
    await tester.pump();
    expect(find.text('Study desk'), findsOneWidget);
    expect(find.textContaining('View all'), findsNothing);

    await tester.tap(find.text('Remove all'));
    await tester.pump();
    expect(find.text('Recent Search'), findsNothing);
  });

  testWidgets('Tapping a term fills the field; submitting records history', (
    tester,
  ) async {
    final cubit = await _pump(tester);
    await tester.tap(find.bySemanticsLabel('Search Adibreak Pants'));
    await tester.pump();
    expect(find.widgetWithText(TextField, 'Adibreak Pants'), findsOneWidget);
    expect(cubit.state.first, 'Adibreak Pants');

    await tester.enterText(find.byType(TextField), 'velvet sofa');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    // Submitting records the term and opens the results.
    expect(cubit.state.first, 'velvet sofa');
    expect(find.text('LIST'), findsOneWidget);
    await tester.tap(find.text('LIST'));
    await tester.pumpAndSettle();
    expect(find.text('velvet sofa'), findsNWidgets(2)); // field + history
  });

  testWidgets('Home headline opens Search; history persists across visits', (
    tester,
  ) async {
    _setFigmaView(tester);
    final router = GoRouter(
      initialLocation: AppRoutes.home,
      routes: [
        GoRoute(path: AppRoutes.home, builder: (_, __) => const HomeScreen()),
        GoRoute(
          path: AppRoutes.search,
          builder: (_, __) => const SearchScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => SearchHistoryCubit(),
        child: ScreenUtilInit(
          designSize: RoomoraApp.designSize,
          builder: (_, __) =>
              MaterialApp.router(theme: AppTheme.light, routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Your\nPerfect Home Vibe'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);

    await tester.tap(_removeFor('Superstar Shoes'));
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.tap(find.text('Create Your\nPerfect Home Vibe'));
    await tester.pumpAndSettle();
    expect(find.text('Superstar Shoes'), findsNothing);
  });

  testWidgets('Search matches golden', (tester) async {
    await _pump(tester);
    FocusManager.instance.primaryFocus?.unfocus(); // hide the cursor
    await tester.pump();
    await expectLater(
      find.byType(SearchScreen),
      matchesGoldenFile('goldens/search.png'),
    );
  });
}
