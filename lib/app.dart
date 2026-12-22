import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'core/backend/live_backend.dart';
import 'core/backend/live_sync.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'app_persistence.dart';
import 'features/home/presentation/cubit/catalog_cubit.dart';
import 'features/profile/presentation/cubit/notification_prefs_cubit.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/favorites/presentation/cubit/favorites_cubit.dart';
import 'features/address/presentation/cubit/address_book_cubit.dart';
import 'features/cart/presentation/cubit/cart_cubit.dart';
import 'features/home/presentation/models/home_catalog.dart';
import 'features/order/presentation/cubit/courier_chat_cubit.dart';
import 'features/order/presentation/cubit/orders_cubit.dart';
import 'features/profile/presentation/cubit/security_settings_cubit.dart';
import 'features/profile/presentation/cubit/user_profile_cubit.dart';
import 'features/search/presentation/cubit/search_history_cubit.dart';
import 'features/settings/presentation/cubit/language_cubit.dart';

class RoomoraApp extends StatelessWidget {
  const RoomoraApp({super.key, this.persistence, this.backend});

  /// Saved app state; `null` = start from the Figma defaults, save nothing.
  final AppPersistence? persistence;

  /// The real backend. `null` = demo mode on Figma fixtures (tests,
  /// previews, builds without `--dart-define` configuration).
  final LiveBackend? backend;

  /// Figma frame size; every .w/.h/.sp value scales from this.
  static const Size designSize = Size(428, 926);

  @override
  Widget build(BuildContext context) {
    final backend = this.backend;
    return ScreenUtilInit(
      designSize: designSize,
      minTextAdapt: true,
      // App-scoped state shared across routes.
      builder: (context, _) => MultiBlocProvider(
        providers: backend == null
            ? _demoProviders(persistence)
            : _liveProviders(persistence, backend),
        child: backend == null
            ? _router()
            : RepositoryProvider<LiveBackend>.value(
                value: backend,
                child: _LiveSyncHost(backend: backend, child: _router),
              ),
      ),
    );
  }

  static Widget _router({GlobalKey<ScaffoldMessengerState>? messenger}) =>
      MaterialApp.router(
        title: 'Roomora',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: appRouter,
        scaffoldMessengerKey: messenger,
      );

  /// Device-only settings (search history, security toggles, language,
  /// notification preferences) — the same in both modes.
  static List<BlocProvider> _deviceProviders(
    AppPersistence? p, {
    required bool seeded,
  }) => [
    BlocProvider<SearchHistoryCubit>(
      create: (_) => seeded
          ? p?.createSearchHistory() ?? SearchHistoryCubit()
          : p?.createSearchHistory(fallback: const []) ??
                SearchHistoryCubit(const []),
    ),
    BlocProvider<SecuritySettingsCubit>(
      create: (_) => p?.createSecuritySettings() ?? SecuritySettingsCubit(),
    ),
    BlocProvider<LanguageCubit>(
      create: (_) => p?.createLanguage() ?? LanguageCubit(),
    ),
    BlocProvider<NotificationPrefsCubit>(
      create: (_) => p?.createNotificationPrefs() ?? NotificationPrefsCubit(),
    ),
  ];

  /// Demo: restored from [p] when given, otherwise the Figma placeholders
  /// (first user, six cart items, six favorites, two addresses).
  static List<BlocProvider> _demoProviders(AppPersistence? p) => [
    ..._deviceProviders(p, seeded: true),
    BlocProvider<CatalogCubit>(create: (_) => CatalogCubit.demo()),
    BlocProvider<UserProfileCubit>(
      create: (_) => p?.createUserProfile() ?? UserProfileCubit(),
    ),
    BlocProvider<OrdersCubit>(
      create: (_) => p?.createOrders() ?? OrdersCubit(),
    ),
    BlocProvider<AddressBookCubit>(
      create: (_) => p?.createAddressBook() ?? AddressBookCubit(),
    ),
    BlocProvider<AuthCubit>(create: (_) => p?.createAuth() ?? AuthCubit()),
    BlocProvider<CourierChatCubit>(
      create: (_) => p?.createCourierChat() ?? CourierChatCubit(),
    ),
    BlocProvider<FavoritesCubit>(
      create: (_) =>
          p?.createFavorites() ?? FavoritesCubit(HomeCatalog.favoritesSeed),
    ),
    BlocProvider<CartCubit>(
      create: (_) =>
          p?.createCart() ?? CartCubit.withProducts(HomeCatalog.cartSeed),
    ),
  ];

  /// Live: account data starts empty and is loaded from the backend by
  /// [LiveSync]; no Figma placeholders. The session is restored from secure
  /// storage before the app starts, so the splash can route on it.
  static List<BlocProvider> _liveProviders(
    AppPersistence? p,
    LiveBackend backend,
  ) => [
    ..._deviceProviders(p, seeded: false),
    BlocProvider<CatalogCubit>(
      create: (_) => CatalogCubit.live(backend.catalog),
    ),
    BlocProvider<UserProfileCubit>(
      create: (_) => UserProfileCubit(UserProfile.empty),
    ),
    BlocProvider<OrdersCubit>(create: (_) => OrdersCubit()),
    BlocProvider<AddressBookCubit>(create: (_) => AddressBookCubit(const [])),
    BlocProvider<AuthCubit>(
      create: (_) =>
          AuthCubit(AuthState(account: backend.auth.currentUser?.email)),
    ),
    BlocProvider<CourierChatCubit>(create: (_) => CourierChatCubit()),
    BlocProvider<FavoritesCubit>(create: (_) => FavoritesCubit()),
    BlocProvider<CartCubit>(create: (_) => CartCubit()),
  ];
}

/// Owns [LiveSync] for the app's lifetime and shows its error messages.
class _LiveSyncHost extends StatefulWidget {
  const _LiveSyncHost({required this.backend, required this.child});

  final LiveBackend backend;
  final Widget Function({GlobalKey<ScaffoldMessengerState>? messenger}) child;

  @override
  State<_LiveSyncHost> createState() => _LiveSyncHostState();
}

class _LiveSyncHostState extends State<_LiveSyncHost> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final LiveSync _sync;
  StreamSubscription<String>? _messages;

  @override
  void initState() {
    super.initState();
    _sync = LiveSync(
      backend: widget.backend,
      catalog: context.read<CatalogCubit>(),
      auth: context.read<AuthCubit>(),
      profile: context.read<UserProfileCubit>(),
      addresses: context.read<AddressBookCubit>(),
      favorites: context.read<FavoritesCubit>(),
      cart: context.read<CartCubit>(),
      orders: context.read<OrdersCubit>(),
    );
    _messages = _sync.messages.listen(
      (message) => _messenger.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message))),
    );
    unawaited(_sync.start());
  }

  @override
  void dispose() {
    unawaited(_messages?.cancel());
    unawaited(_sync.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepositoryProvider<LiveSync>.value(
    value: _sync,
    child: widget.child(messenger: _messenger),
  );
}
