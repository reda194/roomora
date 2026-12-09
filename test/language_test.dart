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
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/profile/presentation/cubit/user_profile_cubit.dart';
import 'package:roomora/features/profile/presentation/screens/profile_screen.dart';
import 'package:roomora/features/settings/presentation/cubit/language_cubit.dart';
import 'package:roomora/features/settings/presentation/screens/language_screen.dart';

import 'helpers/fonts.dart';

Future<(GoRouter, LanguageCubit)> _pumpApp(
  WidgetTester tester, {
  String initial = AppRoutes.language,
}) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  final language = LanguageCubit();
  addTearDown(language.close);
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.language,
        builder: (_, __) => const LanguageScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: language),
        BlocProvider(create: (_) => UserProfileCubit()),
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
  return (router, language);
}

Finder _svg(String asset) => find.byWidgetPredicate(
  (w) => w is SvgPicture && w.bytesLoader.toString().contains(asset),
);

void main() {
  setUpAll(loadPoppins);

  testWidgets('Language matches Figma geometry at 428x926', (tester) async {
    await _pumpApp(tester);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Language')).center.dx, closeTo(214, 1));
    expect(r(find.text('Suggested Languages')).top, closeTo(135, 1.5));
    expect(r(find.text('Other Languages')).top, closeTo(347, 1.5));

    for (final (name, top) in [
      ('English (UK)', 171.0),
      ('English', 227.0),
      ('Bahasa Indonesia', 283.0),
      ('Chinese', 383.0),
      ('Croatian', 439.0),
      ('Czech', 495.0),
      ('Danish', 551.0),
      ('Filipino', 607.0),
      ('Finnish', 663.0),
    ]) {
      final row = r(find.bySemanticsLabel(name));
      expect(row.top, closeTo(top, 1.5), reason: name);
      expect(row.left, closeTo(24, 0.5), reason: name);
      expect(row.width, closeTo(380, 0.5), reason: name);
    }

    final dividers = _svg(AppAssets.dividerSubtle);
    expect(dividers, findsNWidgets(8)); // 3 suggested (incl. trailing) + 5
    expect(r(dividers.at(0)).top, closeTo(211, 1.5));
    expect(r(dividers.at(2)).top, closeTo(323, 1.5));
    expect(r(dividers.last).top, closeTo(647, 1.5));

    final check = r(_svg(AppAssets.check));
    expect(check.size, const Size(24, 24));
    expect(check.right, closeTo(404, 0.5));
    expect(check.top, closeTo(171, 1.5));
  });

  testWidgets('Tapping a language moves the check and is remembered', (
    tester,
  ) async {
    final (router, language) = await _pumpApp(
      tester,
      initial: AppRoutes.profile,
    );
    // Profile's "Settings" row opens Language.
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Settings'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(LanguageScreen), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Croatian'));
    await tester.pump();
    expect(language.state, 'hr');
    expect(tester.getRect(_svg(AppAssets.check)).top, closeTo(439, 1.5));

    router.pop();
    await tester.pumpAndSettle();
    router.push(AppRoutes.language);
    await tester.pumpAndSettle();
    expect(tester.getRect(_svg(AppAssets.check)).top, closeTo(439, 1.5));
  });

  testWidgets('Language matches golden', (tester) async {
    await _pumpApp(tester);
    await expectLater(
      find.byType(LanguageScreen),
      matchesGoldenFile('goldens/language.png'),
    );
  });
}
