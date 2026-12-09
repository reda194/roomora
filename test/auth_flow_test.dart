import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/features/address/presentation/cubit/address_book_cubit.dart';
import 'package:roomora/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:roomora/features/auth/presentation/screens/create_account_screen.dart';
import 'package:roomora/features/auth/presentation/screens/password_reset_screens.dart';
import 'package:roomora/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:roomora/features/auth/presentation/screens/verification_screen.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/order/presentation/cubit/courier_chat_cubit.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/profile/presentation/screens/password_security_screen.dart';
import 'package:roomora/features/profile/presentation/cubit/security_settings_cubit.dart';
import 'package:roomora/features/search/presentation/cubit/search_history_cubit.dart';
import 'package:roomora/features/splash/presentation/cubit/splash_cubit.dart';
import 'package:roomora/features/splash/presentation/screens/splash_screen.dart';

import 'helpers/fonts.dart';

late AuthCubit _auth;
late CartCubit _cart;
late OrdersCubit _orders;
late FavoritesCubit _favorites;
late AddressBookCubit _addresses;

Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  required String initial,
  Object? extra,
  bool signedIn = false,
}) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  _auth = AuthCubit(
    signedIn
        ? const AuthState(account: 'arlenemc24@gmail.com')
        : const AuthState(),
  );
  _cart = CartCubit.withProducts(HomeCatalog.cartSeed);
  _orders = OrdersCubit()
    ..place(CheckoutOrder.single(HomeCatalog.cartSeed.first));
  _favorites = FavoritesCubit(HomeCatalog.favoritesSeed);
  _addresses = AddressBookCubit();
  for (final c in [_auth, _cart, _orders, _favorites, _addresses]) {
    addTearDown(c.close);
  }
  final router = GoRouter(
    initialLocation: initial,
    initialExtra: extra,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, __) => BlocProvider(
          create: (_) =>
              SplashCubit(duration: const Duration(seconds: 1))..start(),
          child: const SplashScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, __) => const Scaffold(body: Text('ONBOARDING')),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (_, __) => const Scaffold(body: Text('HOME')),
      ),
      GoRoute(
        path: AppRoutes.createAccount,
        builder: (_, __) => const CreateAccountScreen(),
      ),
      GoRoute(path: AppRoutes.signIn, builder: (_, __) => const SignInScreen()),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (_, s) => ResetPasswordScreen(account: s.extra! as String),
      ),
      GoRoute(
        path: AppRoutes.verification,
        builder: (_, s) => switch (s.extra) {
          final VerificationArgs a => VerificationScreen(
            destination: a.destination,
            purpose: a.purpose,
          ),
          final String d => VerificationScreen(destination: d),
          _ => const VerificationScreen(destination: ''),
        },
      ),
      GoRoute(
        path: AppRoutes.passwordSecurity,
        builder: (_, __) => const PasswordSecurityScreen(
          initialTab: PasswordSecurityTab.security,
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _auth),
        BlocProvider.value(value: _cart),
        BlocProvider.value(value: _orders),
        BlocProvider.value(value: _favorites),
        BlocProvider.value(value: _addresses),
        BlocProvider(create: (_) => CourierChatCubit()),
        BlocProvider(create: (_) => SearchHistoryCubit()),
        BlocProvider(create: (_) => SecuritySettingsCubit()),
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

FilledButton _button(WidgetTester tester, String label) =>
    tester.widget<FilledButton>(
      find.ancestor(of: find.text(label), matching: find.byType(FilledButton)),
    );

Future<void> _enterCode(WidgetTester tester) async {
  await tester.enterText(find.byType(EditableText).first, '12345');
  await tester.pump();
  await tester.tap(find.text('Submit'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadPoppins);

  group('AuthCubit', () {
    test('validates account and password', () {
      expect(AuthCubit.isValidAccount('arlene@mail.com'), isTrue);
      expect(AuthCubit.isValidAccount('802-508-7676'), isTrue);
      expect(AuthCubit.isValidAccount('arlene'), isFalse);
      final auth = AuthCubit();
      expect(auth.signIn('nope', 'longenough'), SignInError.invalidAccount);
      expect(auth.signIn('a@b.co', 'short'), SignInError.invalidPassword);
      expect(auth.state.isSignedIn, isFalse);
      expect(auth.signIn(' a@b.co ', 'longenough'), isNull);
      expect(auth.state.account, 'a@b.co');
      auth.signOut();
      expect(auth.state.isSignedIn, isFalse);
    });
  });

  testWidgets('Sign In: explains errors, then signs in to Home', (
    tester,
  ) async {
    await _pumpApp(tester, initial: AppRoutes.signIn);
    expect(_button(tester, 'Sign In').onPressed, isNull);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'arlene');
    await tester.enterText(fields.at(1), 'password123');
    await tester.pump();
    await tester.tap(find.text('Sign In').last);
    await tester.pump();
    expect(find.text('Enter a valid email or phone number.'), findsOneWidget);

    await tester.enterText(fields.at(0), 'arlenemc24@gmail.com');
    await tester.tap(find.text('Sign In').last);
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(_auth.state.account, 'arlenemc24@gmail.com');
  });

  testWidgets('Create Account ↔ Sign In links', (tester) async {
    await _pumpApp(tester, initial: AppRoutes.createAccount);
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Already have an account? Sign In'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.bySemanticsLabel('Already have an account? Sign In'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.bySemanticsLabel("Don't have an account? Sign Up"),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.bySemanticsLabel("Don't have an account? Sign Up"));
    await tester.pumpAndSettle();
    expect(find.byType(CreateAccountScreen), findsOneWidget);
  });

  testWidgets('Sign-up verification signs in', (tester) async {
    await _pumpApp(
      tester,
      initial: AppRoutes.verification,
      extra: 'arlene@mail.com',
    );
    await _enterCode(tester);
    expect(find.text('HOME'), findsOneWidget);
    expect(_auth.state.account, 'arlene@mail.com');
  });

  testWidgets('Forgot password → code → new password → Sign In', (
    tester,
  ) async {
    await _pumpApp(tester, initial: AppRoutes.signIn);
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
    expect(_button(tester, 'Send Code').onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'arlene@mail.com');
    await tester.pump();
    await tester.tap(find.text('Send Code'));
    await tester.pumpAndSettle();

    final verify = tester.widget<VerificationScreen>(
      find.byType(VerificationScreen),
    );
    expect(verify.purpose, VerificationPurpose.resetPassword);
    await _enterCode(tester);
    expect(find.byType(ResetPasswordScreen), findsOneWidget);
    expect(
      find.text('Create a new password for arlene@mail.com.'),
      findsOneWidget,
    );
    expect(_auth.state.isSignedIn, isFalse); // a reset doesn't sign in

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'short');
    await tester.pump();
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    await tester.enterText(fields.at(0), 'newpassword');
    await tester.enterText(fields.at(1), 'newpassw0rd');
    await tester.pump();
    expect(find.text("Passwords don't match."), findsOneWidget);
    expect(_button(tester, 'Reset Password').onPressed, isNull);
    await tester.enterText(fields.at(1), 'newpassword');
    await tester.pump();
    await tester.tap(find.text('Reset Password'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(
      find.text('Password updated. Sign in with your new password.'),
      findsOneWidget,
    );
  });

  testWidgets('Splash: signed-in users skip onboarding', (tester) async {
    await _pumpApp(tester, initial: AppRoutes.splash, signedIn: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('Splash: signed-out users see onboarding', (tester) async {
    await _pumpApp(tester, initial: AppRoutes.splash);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('ONBOARDING'), findsOneWidget);
  });

  testWidgets('Delete account: confirm, wipe data, sign out', (tester) async {
    await _pumpApp(tester, initial: AppRoutes.passwordSecurity, signedIn: true);
    await tester.tap(find.text('Delete Account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(_cart.state, isNotEmpty);

    await tester.tap(find.text('Delete Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete Account').last);
    await tester.pumpAndSettle();
    expect(find.byType(CreateAccountScreen), findsOneWidget);
    expect(_auth.state.isSignedIn, isFalse);
    expect(_cart.state, isEmpty);
    expect(_orders.state, isEmpty);
    expect(_favorites.state, isEmpty);
    expect(_addresses.state, isEmpty);
  });

  testWidgets('Sign In matches golden', (tester) async {
    await _pumpApp(tester, initial: AppRoutes.signIn);
    await expectLater(
      find.byType(SignInScreen),
      matchesGoldenFile('goldens/sign_in.png'),
    );
  });
}
