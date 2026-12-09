import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/features/splash/presentation/cubit/splash_cubit.dart';
import 'package:roomora/features/splash/presentation/screens/splash_screen.dart';

import 'helpers/fonts.dart';

Widget _splashHarness(SplashCubit cubit) => ScreenUtilInit(
  designSize: RoomoraApp.designSize,
  builder: (_, __) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: BlocProvider.value(value: cubit, child: const SplashScreen()),
  ),
);

void main() {
  setUpAll(loadPoppins);

  test('SplashCubit emits SplashCompleted after its duration', () async {
    final cubit = SplashCubit(duration: const Duration(milliseconds: 10));
    expect(cubit.state, const SplashInitial());
    cubit.start();
    await expectLater(cubit.stream, emits(const SplashCompleted()));
    await cubit.close();
  });

  testWidgets('Splash matches Figma geometry at 428x926', (tester) async {
    tester.view.physicalSize = const Size(428, 926);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final cubit = SplashCubit(duration: const Duration(hours: 1));
    await tester.pumpWidget(_splashHarness(cubit));
    await tester.pump();

    final logo = tester.getRect(find.byType(SvgPicture));
    final title = tester.getRect(find.text('ROOMORA'));

    // Figma: logo at x=112+34.92, y=350, 134.156x135.
    expect(logo.left, closeTo(146.92, 0.5));
    expect(logo.top, closeTo(350, 0.5));
    expect(logo.width, closeTo(134.156, 0.5));
    expect(logo.height, closeTo(135, 0.5));
    // Figma: title at y=350+175=525, height 51.
    expect(title.top, closeTo(525, 0.5));
    expect(title.height, closeTo(51, 0.5));
    expect(title.center.dx, closeTo(214, 0.5));

    await expectLater(
      find.byType(SplashScreen),
      matchesGoldenFile('goldens/splash.png'),
    );
    await cubit.close();
  });
}
