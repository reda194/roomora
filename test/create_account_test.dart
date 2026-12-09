import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_text_field.dart';
import 'package:roomora/core/widgets/social_button.dart';
import 'package:roomora/features/auth/presentation/screens/create_account_screen.dart';

import 'helpers/fonts.dart';

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  // Figma status bar height, so SafeArea matches the design frame.
  tester.view.padding = const FakeViewPadding(top: 47);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: RoomoraApp.designSize,
      builder: (_, __) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const CreateAccountScreen(),
      ),
    ),
  );
  await tester.pump();
}

Finder _field(int i) => find.byType(AppTextField).at(i);
Finder get _createButton => find.byType(FilledButton);

void main() {
  setUpAll(loadPoppins);

  testWidgets('Create Account matches Figma geometry at 428x926', (
    tester,
  ) async {
    await _pump(tester);

    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.text('Create Account').first).top, closeTo(71, 0.5));
    expect(r(find.text('Username')).top, closeTo(153, 1));

    // Fields: left 24, 380 x 50, tops 191 / 295 / 399.
    for (final (i, top) in [(0, 191.0), (1, 295.0), (2, 399.0)]) {
      final f = r(_field(i));
      expect(f.left, closeTo(24, 0.5));
      expect(f.width, closeTo(380, 0.5));
      expect(f.height, closeTo(50, 0.5));
      expect(f.top, closeTo(top, 1), reason: 'field $i top');
    }

    final button = r(_createButton);
    expect(button.top, closeTo(485, 1));
    expect(button.size, const Size(380, 56));

    final google = r(find.byType(SocialButton).at(0));
    final facebook = r(find.byType(SocialButton).at(1));
    expect(google.top, closeTo(628, 1));
    expect(facebook.top, closeTo(699, 1));
    expect(google.size, const Size(380, 56));
  });

  testWidgets('Create Account button enables only when all fields are filled', (
    tester,
  ) async {
    await _pump(tester);
    FilledButton button() => tester.widget<FilledButton>(_createButton);

    expect(button().onPressed, isNull);

    await tester.enterText(find.byType(TextField).at(0), 'Arlene McCoy');
    await tester.enterText(
      find.byType(TextField).at(1),
      'arlenemc24@gmail.com',
    );
    await tester.pump();
    expect(button().onPressed, isNull);

    await tester.enterText(find.byType(TextField).at(2), 'Arlene9842');
    await tester.pump();
    expect(button().onPressed, isNotNull);

    await tester.enterText(find.byType(TextField).at(0), '   ');
    await tester.pump();
    expect(button().onPressed, isNull, reason: 'whitespace-only username');
  });

  testWidgets('Password starts hidden and the eye toggles visibility', (
    tester,
  ) async {
    await _pump(tester);
    TextField password() =>
        tester.widget<TextField>(find.byType(TextField).at(2));

    expect(password().obscureText, isTrue);
    await tester.tap(find.bySemanticsLabel('Show password'));
    await tester.pump();
    expect(password().obscureText, isFalse);
    await tester.tap(find.bySemanticsLabel('Hide password'));
    await tester.pump();
    expect(password().obscureText, isTrue);
  });

  testWidgets('Create Account empty & filled states match goldens', (
    tester,
  ) async {
    await _pump(tester);
    await expectLater(
      find.byType(CreateAccountScreen),
      matchesGoldenFile('goldens/create_account_empty.png'),
    );

    await tester.enterText(find.byType(TextField).at(0), 'Arlene McCoy');
    await tester.enterText(
      find.byType(TextField).at(1),
      'arlenemc24@gmail.com',
    );
    await tester.enterText(find.byType(TextField).at(2), 'Arlene9842');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(CreateAccountScreen),
      matchesGoldenFile('goldens/create_account_filled.png'),
    );
  });
}
