import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'app_persistence.dart';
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
  const RoomoraApp({super.key, this.persistence});

  /// Saved app state; `null` = start from the Figma defaults, save nothing.
  final AppPersistence? persistence;

  /// Figma frame size; every .w/.h/.sp value scales from this.
  static const Size designSize = Size(428, 926);

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: designSize,
      minTextAdapt: true,
      // App-scoped state shared across routes.
      builder: (context, _) => MultiBlocProvider(
        providers: _providers(persistence),
        child: MaterialApp.router(
          title: 'Roomora',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          routerConfig: appRouter,
        ),
      ),
    );
  }

  /// App-scoped state shared across routes: restored from [p] when given,
  /// otherwise the Figma placeholders (first user, six cart items, six
  /// favorites, two addresses).
  static List<BlocProvider> _providers(AppPersistence? p) => [
    BlocProvider<SearchHistoryCubit>(
      create: (_) => p?.createSearchHistory() ?? SearchHistoryCubit(),
    ),
    BlocProvider<UserProfileCubit>(
      create: (_) => p?.createUserProfile() ?? UserProfileCubit(),
    ),
    BlocProvider<SecuritySettingsCubit>(
      create: (_) => p?.createSecuritySettings() ?? SecuritySettingsCubit(),
    ),
    BlocProvider<LanguageCubit>(
      create: (_) => p?.createLanguage() ?? LanguageCubit(),
    ),
    BlocProvider<OrdersCubit>(
      create: (_) => p?.createOrders() ?? OrdersCubit(),
    ),
    BlocProvider<AddressBookCubit>(
      create: (_) => p?.createAddressBook() ?? AddressBookCubit(),
    ),
    BlocProvider<AuthCubit>(create: (_) => p?.createAuth() ?? AuthCubit()),
    BlocProvider<NotificationPrefsCubit>(
      create: (_) => p?.createNotificationPrefs() ?? NotificationPrefsCubit(),
    ),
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
}
