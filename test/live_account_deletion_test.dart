import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/backend/api_client.dart';
import 'package:roomora/core/backend/app_config.dart';
import 'package:roomora/core/backend/auth_service.dart';
import 'package:roomora/core/backend/catalog_repository.dart';
import 'package:roomora/core/backend/live_backend.dart';
import 'package:roomora/core/backend/user_data_repository.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/features/address/presentation/cubit/address_book_cubit.dart';
import 'package:roomora/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:roomora/features/order/presentation/cubit/courier_chat_cubit.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/profile/presentation/cubit/security_settings_cubit.dart';
import 'package:roomora/features/profile/presentation/screens/password_security_screen.dart';
import 'package:roomora/features/search/presentation/cubit/search_history_cubit.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;
import 'package:supabase_flutter/supabase_flutter.dart'
    as sb
    show AuthClientOptions;

import 'helpers/fonts.dart';

const _base = 'https://api.test/v1';

/// A live backend whose API answers with [handler]; the session token is
/// always present (the user is signed in).
LiveBackend _backend(MockClientHandler handler) {
  final supabase = SupabaseClient(
    'https://project.supabase.co',
    'sb_publishable_test',
    authOptions: const sb.AuthClientOptions(autoRefreshToken: false),
  );
  final api = ApiClient(
    baseUrl: _base,
    accessToken: () => 'user-token',
    httpClient: MockClient(handler),
  );
  return LiveBackend(
    config: const AppConfig(
      supabaseUrl: 'https://project.supabase.co',
      supabasePublishableKey: 'sb_publishable_test',
      apiBaseUrl: _base,
    ),
    auth: AuthService(supabase.auth),
    api: api,
    catalog: CatalogRepository(api),
    userData: UserDataRepository(supabase, api),
  );
}

void main() {
  setUpAll(loadPoppins);

  late List<http.Request> requests;
  late AuthCubit auth;
  late SearchHistoryCubit history;
  late GoRouter router;

  Future<void> pump(WidgetTester tester, http.Response reply) async {
    tester.view.physicalSize = const Size(428, 926);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    requests = [];
    auth = AuthCubit()..signedUp('sara@example.com');
    history = SearchHistoryCubit(const ['chair']);
    router = GoRouter(
      initialLocation: AppRoutes.passwordSecurity,
      routes: [
        GoRoute(
          path: AppRoutes.passwordSecurity,
          builder: (_, __) => const PasswordSecurityScreen(
            initialTab: PasswordSecurityTab.security,
          ),
        ),
        GoRoute(
          path: AppRoutes.createAccount,
          builder: (_, __) => const Scaffold(body: Text('Create account')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      RepositoryProvider<LiveBackend>.value(
        value: _backend((request) async {
          requests.add(request);
          return reply;
        }),
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: auth),
            BlocProvider.value(value: history),
            BlocProvider(create: (_) => CartCubit()),
            BlocProvider(create: (_) => OrdersCubit()),
            BlocProvider(create: (_) => FavoritesCubit()),
            BlocProvider(create: (_) => AddressBookCubit(const [])),
            BlocProvider(create: (_) => CourierChatCubit()),
            BlocProvider(create: (_) => SecuritySettingsCubit()),
          ],
          child: ScreenUtilInit(
            designSize: RoomoraApp.designSize,
            builder: (_, __) =>
                MaterialApp.router(theme: AppTheme.light, routerConfig: router),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> confirmDeletion(WidgetTester tester) async {
    await tester.tap(find.text('Delete Account').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Past orders are kept'), findsOneWidget);
    await tester.tap(find.text('Delete Account').last);
    await tester.pumpAndSettle();
  }

  testWidgets('deletes on the server first, then wipes this device', (
    tester,
  ) async {
    await pump(tester, http.Response('', 204));
    await confirmDeletion(tester);

    expect(requests, hasLength(1));
    expect(requests.single.method, 'DELETE');
    expect(requests.single.url.toString(), '$_base/me');
    expect(requests.single.headers['Authorization'], 'Bearer user-token');

    expect(auth.state.isSignedIn, isFalse);
    expect(history.state, isEmpty);
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('a failed deletion keeps the account and local data', (
    tester,
  ) async {
    await pump(
      tester,
      http.Response(
        '{"error":{"code":"INTERNAL_SERVER_ERROR","message":"x"}}',
        500,
      ),
    );
    await confirmDeletion(tester);

    expect(requests, hasLength(1));
    expect(auth.state.isSignedIn, isTrue);
    expect(history.state, ['chair']);
    expect(find.textContaining('was not deleted'), findsOneWidget);
    expect(find.text('Create account'), findsNothing);
  });

  testWidgets('cancelling the confirmation sends nothing', (tester) async {
    await pump(tester, http.Response('', 204));
    await tester.tap(find.text('Delete Account').first);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(214, 100)); // outside the sheet
    await tester.pumpAndSettle();

    expect(requests, isEmpty);
    expect(auth.state.isSignedIn, isTrue);
  });
}
