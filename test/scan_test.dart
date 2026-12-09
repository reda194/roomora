import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/features/ai/presentation/scan.dart';
import 'package:roomora/features/ai/presentation/screens/ai_chat_screen.dart';
import 'package:roomora/features/ai/presentation/screens/ai_welcome_screen.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:roomora/features/favorites/presentation/widgets/product_grid.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/profile/presentation/cubit/user_profile_cubit.dart';

import 'helpers/fonts.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: AppRoutes.ai,
    routes: [
      GoRoute(path: AppRoutes.ai, builder: (_, __) => const AiWelcomeScreen()),
      GoRoute(
        path: AppRoutes.aiChat,
        builder: (_, s) =>
            AiChatScreen(photoPath: (s.extra as AiChatArgs?)?.photoPath),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => UserProfileCubit()),
        BlocProvider(create: (_) => FavoritesCubit(HomeCatalog.favoritesSeed)),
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
}

void main() {
  setUpAll(loadPoppins);

  late PhotoPicker original;
  setUp(() => original = Scan.picker);
  tearDown(() => Scan.picker = original);

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Scan'));
    await tester.pumpAndSettle();
    expect(find.text('Scan furniture'), findsOneWidget);
  }

  testWidgets('Library photo → AI Roomora answers with similar pieces', (
    tester,
  ) async {
    ScanSource? asked;
    Scan.picker = (source) async {
      asked = source;
      return '/tmp/roomora-scan.jpg';
    };
    await _pumpApp(tester);
    await openSheet(tester);
    await tester.tap(find.text('Choose from Library'));
    await tester.pumpAndSettle();

    expect(asked, ScanSource.library);
    expect(find.byType(AiChatScreen), findsOneWidget);
    expect(find.text('Here are pieces that match your photo'), findsOneWidget);
    expect(find.byType(ProductGridCard), findsWidgets);
    expect(find.text('Quick Actions'), findsNothing);
  });

  testWidgets('Backing out of the picker stays put', (tester) async {
    Scan.picker = (_) async => null;
    await _pumpApp(tester);
    await openSheet(tester);
    await tester.tap(find.text('Take Photo'));
    await tester.pumpAndSettle();
    expect(find.byType(AiWelcomeScreen), findsOneWidget);
    expect(find.byType(AiChatScreen), findsNothing);
  });

  testWidgets('No camera (e.g. simulator) suggests the library', (
    tester,
  ) async {
    Scan.picker = (_) async => throw Exception('no camera');
    await _pumpApp(tester);
    await openSheet(tester);
    await tester.tap(find.text('Take Photo'));
    await tester.pumpAndSettle();
    expect(find.textContaining("camera isn't available"), findsOneWidget);
    expect(find.byType(AiChatScreen), findsNothing);
  });
}
