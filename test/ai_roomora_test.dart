import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_bottom_nav_bar.dart';
import 'package:roomora/features/ai/presentation/models/ai_assistant.dart';
import 'package:roomora/features/ai/presentation/models/voice_input.dart';
import 'package:roomora/features/ai/presentation/screens/ai_chat_screen.dart';
import 'package:roomora/features/ai/presentation/screens/ai_voice_screen.dart';
import 'package:roomora/features/ai/presentation/screens/ai_welcome_screen.dart';
import 'package:roomora/features/ai/presentation/widgets/ai_widgets.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:roomora/features/favorites/presentation/widgets/product_grid.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/profile/presentation/cubit/user_profile_cubit.dart';

import 'helpers/fonts.dart';

const _fastVoice = ScriptedVoiceInput(
  wordInterval: Duration(milliseconds: 100),
);

Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  String initial = AppRoutes.aiChat,
}) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (_, __) => const Scaffold(body: Text('HOME')),
      ),
      GoRoute(path: AppRoutes.ai, builder: (_, __) => const AiWelcomeScreen()),
      GoRoute(path: AppRoutes.aiChat, builder: (_, __) => const AiChatScreen()),
      GoRoute(
        path: AppRoutes.aiVoice,
        builder: (_, __) => const AiVoiceScreen(input: _fastVoice),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => UserProfileCubit()),
        BlocProvider(create: (_) => FavoritesCubit(HomeCatalog.favoritesSeed)),
        BlocProvider(
          create: (_) => CartCubit.withProducts([HomeCatalog.featured.first]),
        ),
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
  return router;
}

Future<void> _precache(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await tester.pump();
}

void main() {
  setUpAll(loadPoppins);

  group('AiAssistant', () {
    const ai = AiAssistant();

    test('"Stylish Sofas by Roomora" gives Figma\'s answer', () {
      final a = ai.search('Stylish Sofas by Roomora');
      expect(
        a.headline,
        'Here are Elegant Sofas from Roomora for Modern Living',
      );
      expect(a.products.map((p) => p.name), [
        'Duplo high chair',
        'B2 lounge chair',
        'Ox eyes chair',
        'Ox duplo high',
        'D4 lounge arm wood',
        'Solace Chair',
      ]);
    });

    test('budget filters to ≤ \$150, cheapest first', () {
      final a = ai.search('budget-friendly chairs');
      expect(a.products.every((p) => p.price <= 150), isTrue);
      expect(a.products.map((p) => p.price), [115, 120]);
    });

    test('names match; unknown asks again', () {
      expect(ai.search('duplo').products.map((p) => p.name), [
        'Duplo high chair',
        'Ox duplo high',
      ]);
      expect(ai.search('quantum toaster').isEmpty, isTrue);
    });

    test('attachment → similar items by price, excluding itself', () {
      final ox = HomeCatalog.cartSeed[3]; // $160
      final a = ai.search('', attachment: ox);
      expect(a.headline, 'Here are pieces like the Ox eyes chair');
      expect(a.products.any((p) => p.id == ox.id), isFalse);
      expect(a.products.first.price, anyOf(172, 175));
    });

    test('quick actions', () {
      final liked = [HomeCatalog.cartSeed[5], HomeCatalog.cartSeed[2]];
      final deals = ai.quickAction(
        AiQuickAction.dealsOnFavorites,
        favorites: liked,
      );
      expect(deals.products.map((p) => p.price), [115, 185]);
      final picks = ai.quickAction(
        AiQuickAction.findProducts,
        favorites: liked,
      );
      expect(picks.products.take(4).any((p) => p.id == liked[0].id), isFalse);
      expect(ai.quickAction(AiQuickAction.trending).products, hasLength(6));
    });
  });

  testWidgets('Welcome matches Figma geometry (1:7730)', (tester) async {
    final router = await _pumpApp(tester, initial: AppRoutes.ai);
    Rect r(Finder f) => tester.getRect(f);
    final burst = r(find.byType(AiBurst));
    expect(burst.size, const Size(237, 237));
    expect(burst.top, closeTo(238, 1.5));
    expect(burst.center.dx, closeTo(210.5, 0.5));
    expect(
      r(find.text('Buy Furniture Smarter with AI')).top,
      closeTo(515, 1.5),
    );
    expect(
      r(find.widgetWithText(FilledButton, 'Get Started')),
      const Rect.fromLTWH(115, 637, 198, 56),
    );
    expect(
      tester.widget<AppBottomNavBar>(find.byType(AppBottomNavBar)).currentTab,
      AppTab.home,
    );
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    expect(find.byType(AiChatScreen), findsOneWidget);
    expect(router.canPop(), isTrue);
  });

  testWidgets('Chat greeting matches Figma geometry (1:11167)', (tester) async {
    await _pumpApp(tester);
    Rect r(Finder f) => tester.getRect(f);
    expect(find.text('👋 Hi, Arlene!'), findsOneWidget);
    expect(r(find.text('Say anything...')).top, closeTo(238.25, 1.5));
    expect(r(find.text('Quick Actions')).top, closeTo(304, 1.5));
    final cards = [
      for (final a in AiQuickAction.values) r(find.bySemanticsLabel(a.title)),
    ];
    expect(cards.map((c) => c.top.roundToDouble()), [351, 465, 560]);
    expect(cards.first.left, 20);
    expect(cards.first.width, 388);
    final bar = r(find.byType(AiPromptBar));
    expect(bar.top, closeTo(820, 0.5));
    expect(bar.height, 56);
    expect(
      r(find.bySemanticsLabel('Speak to AI Roomora')),
      const Rect.fromLTWH(352, 820, 56, 56),
    );
  });

  testWidgets('Typing a request shows Figma\'s results (1:11394)', (
    tester,
  ) async {
    await _pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'Stylish Sofas by Roomora');
    await tester.pump();
    expect(find.bySemanticsLabel('Send'), findsOneWidget); // mic → send
    await tester.tap(find.bySemanticsLabel('Send'));
    await tester.pumpAndSettle();
    final headline = find.text(
      'Here are Elegant Sofas from Roomora for Modern Living',
    );
    expect(headline, findsOneWidget);
    expect(
      tester.getRect(find.byType(ProductGridCard).first).topLeft,
      const Offset(24, 257),
    );
    expect(find.text('Quick Actions'), findsNothing);
    // The field is cleared for the next question.
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('Quick action answers', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.bySemanticsLabel(AiQuickAction.trending.title));
    await tester.pumpAndSettle();
    expect(find.text('Here’s what’s trending at Roomora'), findsOneWidget);
  });

  testWidgets('Voice: listens, shows the transcript, then answers', (
    tester,
  ) async {
    await _pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Speak to AI Roomora'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(AiVoiceScreen), findsOneWidget);
    expect(find.text('AI Roomora is Listening...'), findsOneWidget);

    // After the first phrase: it's committed in quotes; the next is live.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('"Stylish Sofas by Roomora"'), findsOneWidget);
    expect(
      find.textContaining('Budget-Friendly', findRichText: true),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(AiVoiceScreen.finishDelay);
    await tester.pumpAndSettle();
    expect(find.byType(AiVoiceScreen), findsNothing);
    expect(
      find.text('Here are Elegant Sofas from Roomora for Modern Living'),
      findsOneWidget,
    );
  });

  testWidgets('Attach a product (1:11498) to find similar ones', (
    tester,
  ) async {
    await _pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Attach a product'));
    await tester.pumpAndSettle();
    expect(find.text('Find similar to…'), findsOneWidget);
    await tester.tap(find.text('Ox eyes chair'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Remove Ox eyes chair'), findsOneWidget);
    expect(find.bySemanticsLabel('Send'), findsOneWidget);

    // Removing it returns to the mic.
    await tester.tap(find.bySemanticsLabel('Remove Ox eyes chair'));
    await tester.pump();
    expect(find.bySemanticsLabel('Speak to AI Roomora'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Attach a product'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ox eyes chair'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Here are pieces like the Ox eyes chair'), findsOneWidget);
    expect(find.bySemanticsLabel('Remove Ox eyes chair'), findsNothing);
  });

  testWidgets('Goldens: welcome, chat, results', (tester) async {
    await _pumpApp(tester, initial: AppRoutes.ai);
    await _precache(tester);
    await expectLater(
      find.byType(AiWelcomeScreen),
      matchesGoldenFile('goldens/ai_welcome.png'),
    );
  });

  testWidgets('Golden: chat greeting', (tester) async {
    await _pumpApp(tester);
    await expectLater(
      find.byType(AiChatScreen),
      matchesGoldenFile('goldens/ai_chat.png'),
    );
  });

  testWidgets('Golden: results', (tester) async {
    await _pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'Stylish Sofas by Roomora');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await _precache(tester);
    await expectLater(
      find.byType(AiChatScreen),
      matchesGoldenFile('goldens/ai_results.png'),
    );
  });

  testWidgets('Golden: voice', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Speak to AI Roomora'));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _precache(tester);
    await expectLater(
      find.byType(AiVoiceScreen),
      matchesGoldenFile('goldens/ai_voice.png'),
    );
    // Let it finish so no timers are left running.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}
