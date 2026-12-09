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
import 'package:roomora/core/widgets/app_text_field.dart';
import 'package:roomora/core/widgets/segmented_tabs.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/profile/presentation/cubit/security_settings_cubit.dart';
import 'package:roomora/features/profile/presentation/cubit/user_profile_cubit.dart';
import 'package:roomora/features/profile/presentation/screens/password_security_screen.dart';
import 'package:roomora/features/profile/presentation/screens/profile_screen.dart';

import 'helpers/fonts.dart';

Future<(GoRouter, SecuritySettingsCubit)> _pumpApp(
  WidgetTester tester, {
  String initial = AppRoutes.passwordSecurity,
}) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  final security = SecuritySettingsCubit();
  addTearDown(security.close);
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.passwordSecurity,
        builder: (_, __) => const PasswordSecurityScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: security),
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
  return (router, security);
}

Finder _field(int i) => find.byType(TextField).at(i);
Finder get _update => find.widgetWithText(FilledButton, 'Update');

/// Figma filled state (1:9857).
Future<void> _fillFigmaSample(WidgetTester tester) async {
  await tester.enterText(_field(0), 'Arlene9842');
  await tester.enterText(_field(1), r'Arlene9928@$');
  await tester.enterText(_field(2), r'Arlene9928@$');
  await tester.pump();
}

Future<void> _openSecurityTab(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Security').last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadPoppins);

  test('SecuritySettingsCubit toggles each setting', () {
    final cubit = SecuritySettingsCubit();
    expect(cubit.state, const SecuritySettings());
    cubit.setRememberPassword(false);
    cubit.setTouchId(false);
    expect(
      cubit.state,
      const SecuritySettings(rememberPassword: false, touchId: false),
    );
  });

  testWidgets('Change password tab matches Figma geometry', (tester) async {
    await _pumpApp(tester);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Change Password')).center.dx, closeTo(214, 1));

    final tabs = r(find.byType(SegmentedTabs));
    expect(tabs.topLeft, const Offset(24, 135));
    expect(tabs.width, 380);
    expect(tabs.height, closeTo(53, 1)); // 4 + 10 + 25 + 10 + 4

    for (final (label, top, i) in [
      ('Old password', 204.0, 0),
      ('New password', 308.0, 1),
      ('Confirm password', 412.0, 2),
    ]) {
      expect(r(find.text(label)).top, closeTo(top, 1.5), reason: label);
      final field = r(find.byType(AppTextField).at(i));
      expect(field.top, closeTo(top + 38, 1.5), reason: label);
      expect(field.size, const Size(380, 50));
    }
    final button = r(_update);
    expect(button.top, closeTo(824, 0.5));
    expect(button.size, const Size(380, 56));
  });

  testWidgets('Update needs old + matching new (≥8, different from old)', (
    tester,
  ) async {
    await _pumpApp(tester);
    FilledButton button() => tester.widget(_update);
    expect(button().onPressed, isNull);

    await _fillFigmaSample(tester);
    expect(button().onPressed, isNotNull);

    await tester.enterText(_field(2), r'Arlene9928@'); // mismatch
    await tester.pump();
    expect(button().onPressed, isNull);

    await tester.enterText(_field(1), 'short1');
    await tester.enterText(_field(2), 'short1');
    await tester.pump();
    expect(button().onPressed, isNull, reason: 'too short');

    await tester.enterText(_field(1), 'Arlene9842');
    await tester.enterText(_field(2), 'Arlene9842');
    await tester.pump();
    expect(button().onPressed, isNull, reason: 'same as old');
  });

  testWidgets('Passwords are hidden by default', (tester) async {
    await _pumpApp(tester);
    for (var i = 0; i < 3; i++) {
      expect(tester.widget<TextField>(_field(i)).obscureText, isTrue);
    }
  });

  testWidgets('Security tab: title, Figma rows, no Update button', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _openSecurityTab(tester);
    Rect r(Finder f) => tester.getRect(f);

    expect(find.text('Security'), findsNWidgets(2)); // title + tab
    expect(find.text('Change Password'), findsNothing);
    expect(_update, findsNothing);

    final switches = find.byType(AppSwitch);
    for (final (label, top, i) in [
      ('Face ID', 212.0, 0),
      ('Remember Password', 268.0, 1),
      ('Touch ID', 324.0, 2),
    ]) {
      expect(r(find.text(label)).top, closeTo(top, 1.5), reason: label);
      final sw = r(switches.at(i));
      expect(sw.size, const Size(40, 22));
      expect(sw.right, closeTo(404, 0.5));
      expect(sw.top, closeTo(top + 1, 1.5), reason: label);
    }
  });

  testWidgets('Switches toggle (switch or label) and persist across visits', (
    tester,
  ) async {
    final (router, security) = await _pumpApp(
      tester,
      initial: AppRoutes.profile,
    );
    await tester.tap(find.bySemanticsLabel('Password & Security'));
    await tester.pumpAndSettle();
    await _openSecurityTab(tester);

    await tester.tap(find.byType(AppSwitch).at(1));
    await tester.pumpAndSettle();
    expect(security.state.rememberPassword, isFalse);
    await tester.tap(find.text('Touch ID'));
    await tester.pumpAndSettle();
    expect(security.state.touchId, isFalse);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Password & Security'));
    await tester.pumpAndSettle();
    await _openSecurityTab(tester);
    final values = tester
        .widgetList<AppSwitch>(find.byType(AppSwitch))
        .map((s) => s.value)
        .toList();
    expect(values, [true, false, false]);
  });

  testWidgets('Password goldens (empty, filled) and Security (Figma 1:10011)', (
    tester,
  ) async {
    final (_, security) = await _pumpApp(tester);
    await expectLater(
      find.byType(PasswordSecurityScreen),
      matchesGoldenFile('goldens/password_empty.png'),
    );
    await _fillFigmaSample(tester);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PasswordSecurityScreen),
      matchesGoldenFile('goldens/password_filled.png'),
    );

    security.setRememberPassword(false); // as in Figma 1:10011
    await _openSecurityTab(tester);
    await expectLater(
      find.byType(PasswordSecurityScreen),
      matchesGoldenFile('goldens/security.png'),
    );
  });
}
