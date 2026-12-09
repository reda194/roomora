import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/core/widgets/app_search_field.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/home/presentation/screens/home_screen.dart';
import 'package:roomora/features/notifications/presentation/models/app_notification.dart';
import 'package:roomora/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:roomora/features/search/presentation/cubit/search_history_cubit.dart';

import 'helpers/fonts.dart';

void _setFigmaView(WidgetTester tester) {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
}

Future<void> _pump(
  WidgetTester tester, {
  List<AppNotification> items = AppNotification.placeholders,
}) async {
  _setFigmaView(tester);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: RoomoraApp.designSize,
      builder: (_, __) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: NotificationsScreen(notifications: items),
      ),
    ),
  );
  await tester.pump();
}

Finder _card(String title) => find.byWidgetPredicate(
  (w) => w is Semantics && (w.properties.label?.startsWith('$title,') ?? false),
);

void main() {
  setUpAll(loadPoppins);

  test('AppNotification.matches searches title and message', () {
    const n = AppNotification.placeholders;
    expect(n[2].matches('bookstore'), isTrue);
    expect(n[2].matches('MISSION'), isTrue);
    expect(n[2].matches('sofa'), isFalse);
  });

  testWidgets('Notification matches Figma geometry at 428x926', (tester) async {
    await _pump(tester);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Notification')).center.dx, closeTo(214, 1));
    expect(
      r(find.byType(AppSearchField)),
      const Rect.fromLTWH(24, 135, 380, 50),
    );
    expect(r(find.text('Today')).top, closeTo(201, 1.5));
    expect(r(find.text('Yesterday')).top, closeTo(335, 1.5));

    for (final (title, top) in [
      ('Purchase Completed!', 237.0),
      ('Essentials', 371.0),
      ('Peripuls Official Bookstore', 469.0),
    ]) {
      final card = r(_card(title));
      expect(card.top, closeTo(top, 1.5), reason: title);
      expect(card.left, 24);
      expect(card.width, 380);
      expect(card.height, closeTo(82, 1.5), reason: title);
    }
    // Date right-aligned inside the 12px padding.
    expect(r(find.text('March 12')).right, closeTo(404 - 12, 1));
    expect(
      r(find.text('Purchase Completed!')).left,
      closeTo(24 + 12 + 40 + 12, 0.5),
    );
  });

  testWidgets('Search filters cards and hides empty groups', (tester) async {
    await _pump(tester);
    await tester.enterText(find.byType(TextField), 'bookstore');
    await tester.pump();
    expect(_card('Peripuls Official Bookstore'), findsOneWidget);
    expect(_card('Purchase Completed!'), findsNothing);
    expect(find.text('Today'), findsNothing);
    expect(find.text('Yesterday'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('No results for “zzz”'), findsOneWidget);
  });

  testWidgets('Empty feed shows a message', (tester) async {
    await _pump(tester, items: const []);
    expect(find.text('No notifications yet'), findsOneWidget);
  });

  testWidgets('Home bell opens Notification', (tester) async {
    _setFigmaView(tester);
    final router = GoRouter(
      initialLocation: AppRoutes.home,
      routes: [
        GoRoute(path: AppRoutes.home, builder: (_, __) => const HomeScreen()),
        GoRoute(
          path: AppRoutes.notifications,
          builder: (_, __) => const NotificationsScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SearchHistoryCubit()),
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
    await tester.tap(find.bySemanticsLabel('Notifications'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
  });

  testWidgets('Notification matches golden', (tester) async {
    await _pump(tester);
    await expectLater(
      find.byType(NotificationsScreen),
      matchesGoldenFile('goldens/notifications.png'),
    );
  });
}
