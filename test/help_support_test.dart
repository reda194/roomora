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
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/profile/presentation/cubit/user_profile_cubit.dart';
import 'package:roomora/features/profile/presentation/screens/profile_screen.dart';
import 'package:roomora/features/support/presentation/models/faq_item.dart';
import 'package:roomora/features/support/presentation/screens/help_support_screen.dart';

import 'helpers/fonts.dart';

void _setFigmaView(WidgetTester tester) {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
}

/// Distinct questions so rows are easy to find.
const _items = [
  FaqItem(question: 'How do I track my order?', answer: 'Use Track Order.'),
  FaqItem(question: 'Can I change my address?', answer: 'Yes, at checkout.'),
  FaqItem(question: 'What is your return policy?', answer: _longAnswer),
  FaqItem(question: 'Do you ship abroad?', answer: 'To selected countries.'),
  FaqItem(question: 'How do I pay?', answer: 'Card or PayPal.'),
];

// Same length as Figma's 4-line answer.
const _longAnswer =
    'Amet minim mollit non deserunt ullamco est sit aliqua dolor do amet '
    'sint. Velit officia consequat duis enim velit mollit. Exercitation '
    'veniam consequat sunt nostrud amet.';

Future<void> _pump(
  WidgetTester tester, {
  List<FaqItem> items = _items,
  int? expanded,
}) async {
  _setFigmaView(tester);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: RoomoraApp.designSize,
      builder: (_, __) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: HelpSupportScreen(items: items, initiallyExpanded: expanded),
      ),
    ),
  );
  await tester.pump();
}

Finder _svg(String asset) => find.byWidgetPredicate(
  (w) => w is SvgPicture && w.bytesLoader.toString().contains(asset),
);

void main() {
  setUpAll(loadPoppins);

  test('FaqItem.matches searches question and answer, case-insensitively', () {
    const item = FaqItem(question: 'Return policy', answer: 'Within 30 days');
    expect(item.matches(''), isTrue);
    expect(item.matches('RETURN'), isTrue);
    expect(item.matches('30 days'), isTrue);
    expect(item.matches('shipping'), isFalse);
  });

  testWidgets('Help & support matches Figma geometry (3rd open)', (
    tester,
  ) async {
    await _pump(tester, expanded: 2);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Help & support')).center.dx, closeTo(214, 1));
    final search = r(find.byType(AppSearchField));
    expect(search, const Rect.fromLTWH(24, 135, 380, 50));

    for (final (i, top) in [
      (0, 209.0),
      (1, 265.0),
      (2, 321.0),
      (3, 501.0),
      (4, 557.0),
    ]) {
      final row = r(find.bySemanticsLabel(_items[i].question));
      expect(row.top, closeTo(top, 1.5), reason: 'row $i');
      expect(row.width, closeTo(380, 0.5));
    }
    expect(r(find.text(_longAnswer)).top, closeTo(361, 1.5));

    final dividers = _svg(AppAssets.dividerSubtle);
    expect(dividers, findsNWidgets(3));
    expect(r(dividers.at(0)).top, closeTo(249, 1.5));
    expect(r(dividers.at(1)).top, closeTo(305, 1.5));
    expect(r(dividers.at(2)).top, closeTo(541, 1.5));

    expect(_svg(AppAssets.chevronUpAlt), findsOneWidget);
    expect(_svg(AppAssets.chevronDownAlt), findsNWidgets(4));
    expect(r(_svg(AppAssets.chevronUpAlt)).right, closeTo(404, 0.5));
  });

  testWidgets('One answer open at a time; tapping again closes it', (
    tester,
  ) async {
    await _pump(tester, expanded: 2);
    await tester.tap(find.bySemanticsLabel(_items[0].question));
    await tester.pump();
    expect(find.text(_items[0].answer), findsOneWidget);
    expect(find.text(_longAnswer), findsNothing);

    await tester.tap(find.bySemanticsLabel(_items[0].question));
    await tester.pump();
    expect(find.text(_items[0].answer), findsNothing);
    expect(_svg(AppAssets.chevronUpAlt), findsNothing);
  });

  testWidgets('Search filters the list; no matches shows a message', (
    tester,
  ) async {
    await _pump(tester);
    await tester.enterText(find.byType(TextField), 'pay');
    await tester.pump();
    expect(find.bySemanticsLabel(_items[4].question), findsOneWidget);
    expect(find.bySemanticsLabel(_items[0].question), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('No results for “zzz”'), findsOneWidget);
  });

  testWidgets('Profile → Help Center opens Help & support', (tester) async {
    _setFigmaView(tester);
    final router = GoRouter(
      initialLocation: AppRoutes.profile,
      routes: [
        GoRoute(
          path: AppRoutes.profile,
          builder: (_, __) => const ProfileScreen(),
        ),
        GoRoute(
          path: AppRoutes.helpSupport,
          builder: (_, __) => const HelpSupportScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => UserProfileCubit()),
          BlocProvider(create: (_) => CartCubit()),
        ],
        child: ScreenUtilInit(
          designSize: RoomoraApp.designSize,
          builder: (_, __) =>
              MaterialApp.router(theme: AppTheme.light, routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.bySemanticsLabel('Help Center'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Help Center'));
    await tester.pumpAndSettle();
    expect(find.byType(HelpSupportScreen), findsOneWidget);
    // Default content is the Figma placeholder FAQ, all collapsed.
    expect(_svg(AppAssets.chevronUpAlt), findsNothing);
  });

  testWidgets('Help & support matches golden (Figma placeholder, 3rd open)', (
    tester,
  ) async {
    await _pump(tester, items: FaqItem.placeholders, expanded: 2);
    await expectLater(
      find.byType(HelpSupportScreen),
      matchesGoldenFile('goldens/help_support.png'),
    );
  });
}
