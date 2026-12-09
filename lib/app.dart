import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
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
  const RoomoraApp({super.key});

  /// Figma frame size; every .w/.h/.sp value scales from this.
  static const Size designSize = Size(428, 926);

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: designSize,
      minTextAdapt: true,
      // App-scoped state shared across routes.
      builder: (context, _) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SearchHistoryCubit()),
          // Placeholder user (Figma) until accounts are backed by an API.
          BlocProvider(create: (_) => UserProfileCubit()),
          BlocProvider(create: (_) => SecuritySettingsCubit()),
          BlocProvider(create: (_) => LanguageCubit()),
          BlocProvider(create: (_) => OrdersCubit()),
          BlocProvider(create: (_) => AddressBookCubit()),
          BlocProvider(create: (_) => AuthCubit()),
          BlocProvider(create: (_) => NotificationPrefsCubit()),
          BlocProvider(create: (_) => CourierChatCubit()),
          // Placeholder: starts with the six Figma favorites.
          BlocProvider(
            create: (_) => FavoritesCubit(HomeCatalog.favoritesSeed),
          ),
          // Placeholder: starts with the six Figma cart items.
          BlocProvider(
            create: (_) => CartCubit.withProducts(HomeCatalog.cartSeed),
          ),
        ],
        child: MaterialApp.router(
          title: 'Roomora',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          routerConfig: appRouter,
        ),
      ),
    );
  }
}
