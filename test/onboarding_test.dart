import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/features/onboarding/presentation/models/onboarding_content.dart';
import 'package:roomora/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:roomora/features/onboarding/presentation/widgets/device_mockup.dart';

import 'helpers/fonts.dart';

Widget _harness() => ScreenUtilInit(
  designSize: RoomoraApp.designSize,
  builder: (_, __) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: const OnboardingScreen(),
  ),
);

Future<void> _pumpAt428x926(WidgetTester tester) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_harness());
  await tester.pump();
}

void main() {
  setUpAll(loadPoppins);

  testWidgets('Onboarding matches Figma geometry at 428x926', (tester) async {
    await _pumpAt428x926(tester);

    final device = tester.getRect(find.byType(DeviceMockup).first);
    final button = tester.getRect(find.byType(FilledButton));
    final title = tester.getRect(find.text(onboardingPages.first.title));
    final skip = tester.getRect(find.text('Skip'));

    // Device: 270.415 x 555 centered at (214.5, 349.5).
    expect(device.width, closeTo(270.415, 0.5));
    expect(device.height, closeTo(555, 0.5));
    expect(device.top, closeTo(72, 0.5));
    expect(device.center.dx, closeTo(214, 0.6));
    // Text block top 559.
    expect(title.top, closeTo(559, 0.5));
    // Button: left 24, top 773, 380 x 56.
    expect(button.left, closeTo(24, 0.5));
    expect(button.top, closeTo(773, 0.5));
    expect(button.width, closeTo(380, 0.5));
    expect(button.height, closeTo(56, 0.5));
    // Skip text box top 843, 25 tall.
    expect(skip.top, closeTo(843, 0.5));
    expect(skip.height, closeTo(25, 0.5));
  });

  testWidgets('Next advances pages; last page shows Get Started without Skip', (
    tester,
  ) async {
    await _pumpAt428x926(tester);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text(onboardingPages[1].title), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text(onboardingPages[2].title), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.ancestor(
              of: find.text('Skip'),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity,
      0,
    );
  });

  testWidgets('Skip jumps to the last page', (tester) async {
    await _pumpAt428x926(tester);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text(onboardingPages.last.title), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
  });
}
