import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/features/auth/presentation/screens/create_account_screen.dart';
import 'package:roomora/features/auth/presentation/screens/verification_screen.dart';
import 'package:roomora/features/auth/presentation/widgets/otp_input.dart';

import 'helpers/fonts.dart';

const _email = 'arlenemc24@gmail.com';

void _setFigmaView(WidgetTester tester) {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47);
  addTearDown(tester.view.reset);
}

Widget _app({required Widget home}) => ScreenUtilInit(
  designSize: RoomoraApp.designSize,
  builder: (_, __) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: home,
  ),
);

Future<void> _pump(WidgetTester tester) async {
  _setFigmaView(tester);
  await tester.pumpWidget(
    _app(home: const VerificationScreen(destination: _email)),
  );
  await tester.pump();
}

Finder get _codeField => find.descendant(
  of: find.byType(OtpInput),
  matching: find.byType(TextField),
);
Finder get _submit => find.byType(FilledButton);

void main() {
  setUpAll(loadPoppins);

  testWidgets('Verification matches Figma geometry at 428x926', (tester) async {
    await _pump(tester);
    Rect r(Finder f) => tester.getRect(f);

    final back = r(find.byType(AppBackButton));
    expect(back.topLeft, const Offset(24, 63));
    expect(back.size, const Size(48, 48));
    expect(r(find.text('Verification')).center.dy, closeTo(87, 1));
    expect(r(find.text('Verification')).center.dx, closeTo(214, 1));

    expect(r(find.text('Verification Code')).top, closeTo(415, 1));

    final code = r(find.byType(OtpInput));
    expect(code.top, closeTo(536, 1));
    expect(code.width, closeTo(348, 0.5)); // 5 x 60 + 4 x 12
    expect(code.height, closeTo(70, 0.5));
    expect(code.center.dx, closeTo(214, 0.5));

    final submit = r(_submit);
    expect(submit.top, closeTo(642, 1));
    expect(submit.size, const Size(380, 56));

    expect(r(find.text('Resend')).top, closeTo(714, 1));
  });

  testWidgets('Submit enables only with 5 digits; non-digits are ignored', (
    tester,
  ) async {
    await _pump(tester);
    FilledButton button() => tester.widget<FilledButton>(_submit);

    expect(button().onPressed, isNull);
    await tester.enterText(_codeField, '63a8!1');
    await tester.pump();
    expect(find.text('6'), findsOneWidget);
    expect(find.text('a'), findsNothing);
    expect(button().onPressed, isNull);

    await tester.enterText(_codeField, '638112');
    await tester.pump();
    // Length limited to 5 → complete.
    expect(button().onPressed, isNotNull);
    // Completing the code dismisses the keyboard (Figma Filled state).
    expect(tester.widget<TextField>(_codeField).focusNode!.hasFocus, isFalse);
  });

  testWidgets('Resend clears the code', (tester) async {
    await _pump(tester);
    await tester.enterText(_codeField, '6381');
    await tester.pump();
    await tester.tap(find.text('Resend'));
    await tester.pump();
    expect(tester.widget<TextField>(_codeField).controller!.text, isEmpty);
  });

  testWidgets('Typing & Filled states match goldens', (tester) async {
    await _pump(tester);
    await tester.enterText(_codeField, '6381');
    await tester.pump();
    await expectLater(
      find.byType(VerificationScreen),
      matchesGoldenFile('goldens/verification_typing.png'),
    );

    await tester.enterText(_codeField, '63811');
    await tester.pump();
    await expectLater(
      find.byType(VerificationScreen),
      matchesGoldenFile('goldens/verification_filled.png'),
    );
  });

  testWidgets('Create Account → Verification shows the entered email; back '
      'returns', (tester) async {
    _setFigmaView(tester);
    final router = GoRouter(
      initialLocation: AppRoutes.createAccount,
      routes: [
        GoRoute(
          path: AppRoutes.createAccount,
          builder: (_, __) => const CreateAccountScreen(),
        ),
        GoRoute(
          path: AppRoutes.verification,
          builder: (_, state) =>
              VerificationScreen(destination: state.extra! as String),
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
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Arlene McCoy');
    await tester.enterText(fields.at(1), '  $_email ');
    await tester.enterText(fields.at(2), 'Arlene9842');
    await tester.pump();
    await tester.tap(find.text('Create Account').last);
    await tester.pumpAndSettle();

    expect(find.byType(VerificationScreen), findsOneWidget);
    expect(find.textContaining(_email, findRichText: true), findsOneWidget);

    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(CreateAccountScreen), findsOneWidget);
  });
}
