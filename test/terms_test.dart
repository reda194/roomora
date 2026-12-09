import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/profile/presentation/cubit/user_profile_cubit.dart';
import 'package:roomora/features/profile/presentation/screens/profile_screen.dart';
import 'package:roomora/features/support/presentation/models/legal_section.dart';
import 'package:roomora/features/support/presentation/screens/terms_screen.dart';

import 'helpers/fonts.dart';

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
        home: const TermsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final _paragraph = LegalSection.placeholderTerms.first.paragraphs.first;

void main() {
  setUpAll(loadPoppins);

  testWidgets('Terms matches Figma geometry at 428x926', (tester) async {
    await _pump(tester);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Terms & Conditions')).center.dx, closeTo(214, 1));
    expect(r(find.text('Terms')).top, closeTo(134, 1.5));
    expect(
      r(find.text('Changes to the Service and/or Terms:')).top,
      closeTo(525, 1.5),
    );

    final paragraphs = find.text(_paragraph);
    expect(paragraphs, findsNWidgets(4));
    for (final (i, top) in [(0, 170.0), (1, 351.0), (2, 561.0), (3, 742.0)]) {
      final p = r(paragraphs.at(i));
      expect(p.top, closeTo(top, 1.5), reason: 'paragraph $i');
      expect(p.left, 24);
      expect(p.width, closeTo(352, 0.5));
    }
  });

  testWidgets('Document scrolls with a visible thumb', (tester) async {
    await _pump(tester);
    final scrollbar = tester.widget<RawScrollbar>(find.byType(RawScrollbar));
    expect(scrollbar.thumbVisibility, isTrue);
    expect(scrollbar.thickness, 6);

    final before = tester.getRect(find.text('Terms')).top;
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Terms')).top, lessThan(before));
  });

  testWidgets('Profile → Terms & Conditions opens it', (tester) async {
    _setFigmaView(tester);
    final router = GoRouter(
      initialLocation: AppRoutes.profile,
      routes: [
        GoRoute(
          path: AppRoutes.profile,
          builder: (_, __) => const ProfileScreen(),
        ),
        GoRoute(path: AppRoutes.terms, builder: (_, __) => const TermsScreen()),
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
    await tester.tap(find.bySemanticsLabel('Terms & Conditions'));
    await tester.pumpAndSettle();
    expect(find.byType(TermsScreen), findsOneWidget);
  });

  testWidgets('Terms matches golden', (tester) async {
    await _pump(tester);
    await expectLater(
      find.byType(TermsScreen),
      matchesGoldenFile('goldens/terms.png'),
    );
  });
}
