import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:roomora/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:roomora/core/constants/app_assets.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/core/widgets/app_bottom_nav_bar.dart';
import 'package:roomora/features/auth/presentation/screens/create_account_screen.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/cart/presentation/screens/cart_screen.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/home/presentation/screens/home_screen.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/order/presentation/screens/order_history_screen.dart';
import 'package:roomora/features/profile/presentation/cubit/user_profile_cubit.dart';
import 'package:roomora/features/profile/presentation/screens/personal_info_screen.dart';
import 'package:roomora/features/profile/presentation/screens/profile_screen.dart';
import 'package:roomora/features/search/presentation/cubit/search_history_cubit.dart';

import 'helpers/fonts.dart';

late AuthCubit _auth;

Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  String initial = AppRoutes.profile,
}) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  _auth = AuthCubit(const AuthState(account: 'arlenemc24@gmail.com'));
  addTearDown(_auth.close);
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: AppRoutes.home, builder: (_, __) => const HomeScreen()),
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(path: AppRoutes.cart, builder: (_, __) => const CartScreen()),
      GoRoute(
        path: AppRoutes.orderHistory,
        builder: (_, __) => const OrderHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.personalInfo,
        builder: (_, __) => const PersonalInfoScreen(),
      ),
      GoRoute(
        path: AppRoutes.createAccount,
        builder: (_, __) => const CreateAccountScreen(),
      ),
      GoRoute(path: AppRoutes.signIn, builder: (_, __) => const SignInScreen()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SearchHistoryCubit()),
        BlocProvider(create: (_) => UserProfileCubit()),
        BlocProvider(create: (_) => OrdersCubit()),
        BlocProvider.value(value: _auth),
        BlocProvider(
          create: (_) => CartCubit.withProducts(HomeCatalog.cartSeed),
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

// Figma rows, 72 apart, plus "My Addresses" (not in Figma) after "Your
// order", which moves the rows below it down one pitch.
const _rows = [
  ('Personal Information', 257.0),
  ('Your order', 329.0),
  ('My Addresses', 401.0),
  ('Wishlist', 473.0),
  ('Password & Security', 545.0),
  ('Notifications Preferences', 617.0),
  ('Terms & Conditions', 723.0),
  ('Help Center', 795.0),
  ('Settings', 867.0),
  ('Sign out', 939.0),
];

void main() {
  setUpAll(loadPoppins);

  testWidgets('Profile matches Figma geometry at 428x926', (tester) async {
    await _pumpApp(tester);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Profile')).center.dx, closeTo(214, 1));
    expect(r(find.bySemanticsLabel('Cart')).right, closeTo(404, 0.5));

    final avatar = r(find.byType(ClipOval));
    expect(avatar, const Rect.fromLTWH(24, 135, 60, 60));
    expect(
      r(find.text(UserProfile.placeholder.fullName)).left,
      closeTo(96, 0.5),
    );

    expect(r(find.text('Account settings')).top, closeTo(219, 1.5));
    expect(r(find.text('Other')).top, closeTo(673, 1.5));

    for (final (label, top) in _rows) {
      final row = r(find.bySemanticsLabel(label));
      expect(row.top, closeTo(top, 1.5), reason: label);
      expect(row.left, closeTo(24, 0.5), reason: label);
      expect(row.width, closeTo(380, 0.5), reason: label);
      expect(row.height, closeTo(40, 0.5), reason: label);
    }

    final dividers = find.byWidgetPredicate(
      (w) =>
          w is SvgPicture &&
          w.bytesLoader.toString().contains(AppAssets.dividerSubtle),
    );
    expect(dividers, findsNWidgets(8)); // 5 + 3 between rows
    expect(r(dividers.first).top, closeTo(313, 1.5));

    final nav = tester.widget<AppBottomNavBar>(find.byType(AppBottomNavBar));
    expect(nav.currentTab, AppTab.profile);
  });

  testWidgets('Home avatar and Profile tab open Profile', (tester) async {
    final router = await _pumpApp(tester, initial: AppRoutes.home);
    await tester.tap(find.bySemanticsLabel('Profile').first);
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    // The bottom bar's Profile tab.
    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomNavBar),
        matching: find.bySemanticsLabel('Profile'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
  });

  testWidgets('Profile tabs: Home goes home, Bag opens History; cart → Cart', (
    tester,
  ) async {
    final router = await _pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Bag'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderHistoryScreen), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Cart'));
    await tester.pumpAndSettle();
    expect(find.byType(CartScreen), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Sign out asks first, then signs out to Sign In', (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Sign out'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    // Scroll a little more so the row clears the floating bar.
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Sign out'));
    await tester.pumpAndSettle();
    // Cancel keeps you signed in.
    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(_auth.state.isSignedIn, isTrue);

    await tester.tap(find.bySemanticsLabel('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(_auth.state.isSignedIn, isFalse);
  });

  testWidgets('Profile matches golden', (tester) async {
    await _pumpApp(tester);
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(ProfileScreen),
      matchesGoldenFile('goldens/profile.png'),
    );
  });
}
