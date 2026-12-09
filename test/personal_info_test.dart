import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/core/widgets/app_text_field.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/profile/presentation/cubit/user_profile_cubit.dart';
import 'package:roomora/features/profile/presentation/screens/personal_info_screen.dart';
import 'package:roomora/features/profile/presentation/screens/profile_screen.dart';

import 'helpers/fonts.dart';

Future<UserProfileCubit> _pumpApp(
  WidgetTester tester, {
  String initial = AppRoutes.personalInfo,
}) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  final user = UserProfileCubit();
  addTearDown(user.close);
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.personalInfo,
        builder: (_, __) => const PersonalInfoScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: user),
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
  return user;
}

Finder _field(int i) => find.byType(TextField).at(i);

/// Figma filled state (1:9759).
Future<void> _fillFigmaSample(WidgetTester tester) async {
  await tester.enterText(_field(0), 'Arlene');
  await tester.enterText(_field(1), 'McCoy');
  await tester.enterText(_field(2), 'arlenemc24@gmail.com');
  await tester.enterText(_field(3), '802-508-7676');
  await tester.pump();
}

void main() {
  setUpAll(loadPoppins);

  group('UserProfile validation', () {
    test('email', () {
      expect(UserProfile.isValidEmail('arlenemc24@gmail.com'), isTrue);
      expect(UserProfile.isValidEmail(' a@b.co '), isTrue);
      expect(UserProfile.isValidEmail('arlene@gmail'), isFalse);
      expect(UserProfile.isValidEmail('arlene gmail.com'), isFalse);
    });

    test('phone: 7–15 digits, common separators', () {
      expect(UserProfile.isValidPhone('802-508-7676'), isTrue);
      expect(UserProfile.isValidPhone('+1 (802) 508 7676'), isTrue);
      expect(UserProfile.isValidPhone('12345'), isFalse);
      expect(UserProfile.isValidPhone('802-508-76ab'), isFalse);
    });

    test('cubit trims and ignores invalid updates', () {
      final cubit = UserProfileCubit();
      cubit.update(
        const UserProfile(
          firstName: ' Jane ',
          lastName: 'Cooper ',
          email: ' jane@x.io',
          phone: '555 0100 22',
        ),
      );
      expect(cubit.state.fullName, 'Jane Cooper');
      expect(cubit.state.email, 'jane@x.io');
      cubit.update(cubit.state.copyWithEmail('bad'));
      expect(cubit.state.email, 'jane@x.io');
    });
  });

  testWidgets('Personal Info matches Figma geometry at 428x926', (
    tester,
  ) async {
    await _pumpApp(tester);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Profile')).center.dx, closeTo(214, 1));
    for (final (label, top, i) in [
      ('First name', 135.0, 0),
      ('Last name', 239.0, 1),
      ('Email', 343.0, 2),
      ('Phone number', 447.0, 3),
    ]) {
      expect(r(find.text(label)).top, closeTo(top, 1), reason: label);
      final field = r(find.byType(AppTextField).at(i));
      expect(field.top, closeTo(top + 38, 1), reason: label);
      expect(field.size, const Size(380, 50));
    }
    final button = r(find.byType(FilledButton));
    expect(button.top, closeTo(824, 0.5));
    expect(button.size, const Size(380, 56));
  });

  testWidgets('Update enables only when every field is valid', (tester) async {
    await _pumpApp(tester);
    FilledButton button() => tester.widget(find.byType(FilledButton));
    expect(button().onPressed, isNull);

    await _fillFigmaSample(tester);
    expect(button().onPressed, isNotNull);

    await tester.enterText(_field(2), 'arlene@gmail');
    await tester.pump();
    expect(button().onPressed, isNull);
  });

  testWidgets('Profile → Personal Information → Update shows new details', (
    tester,
  ) async {
    final user = await _pumpApp(tester, initial: AppRoutes.profile);
    expect(find.text('Arlene McCoy'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Personal Information'));
    await tester.pumpAndSettle();
    expect(find.byType(PersonalInfoScreen), findsOneWidget);

    await tester.enterText(_field(0), 'Jane');
    await tester.enterText(_field(1), 'Cooper');
    await tester.enterText(_field(2), 'jane.cooper@mail.com');
    await tester.enterText(_field(3), '555-010-2030');
    await tester.pump();
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Jane Cooper'), findsOneWidget);
    expect(find.text('jane.cooper@mail.com'), findsOneWidget);
    expect(user.state.phone, '555-010-2030');
  });

  testWidgets('Personal Info empty & filled states match goldens', (
    tester,
  ) async {
    await _pumpApp(tester);
    await expectLater(
      find.byType(PersonalInfoScreen),
      matchesGoldenFile('goldens/personal_info_empty.png'),
    );
    await _fillFigmaSample(tester);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PersonalInfoScreen),
      matchesGoldenFile('goldens/personal_info_filled.png'),
    );
  });
}

extension on UserProfile {
  UserProfile copyWithEmail(String email) => UserProfile(
    firstName: firstName,
    lastName: lastName,
    email: email,
    phone: phone,
  );
}
