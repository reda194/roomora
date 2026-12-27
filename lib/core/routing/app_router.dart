import '../backend/live_backend.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/create_account_screen.dart';
import '../../features/auth/presentation/screens/password_reset_screens.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/screens/verification_screen.dart';
import '../../features/cart/presentation/screens/cart_screen.dart';
import '../../features/checkout/presentation/models/checkout_order.dart';
import '../../features/checkout/presentation/screens/checkout_screen.dart';
import '../../features/order/presentation/screens/order_history_screen.dart';
import '../../features/order/presentation/screens/order_success_screen.dart';
import '../../features/payment/presentation/screens/payment_failed_screen.dart';
import '../../features/payment/presentation/screens/payment_method_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/search/presentation/screens/search_screen.dart';
import '../../features/settings/presentation/screens/language_screen.dart';
import '../../features/support/presentation/screens/help_support_screen.dart';
import '../../features/support/presentation/screens/terms_screen.dart';
import '../../features/home/presentation/models/home_models.dart';
import '../../features/product/presentation/screens/product_details_screen.dart';
import '../../features/profile/presentation/screens/password_security_screen.dart';
import '../../features/profile/presentation/screens/personal_info_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/splash/presentation/cubit/splash_cubit.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../../features/order/presentation/cubit/orders_cubit.dart';
import '../../features/order/presentation/screens/courier_chat_screen.dart';
import '../../features/order/presentation/screens/order_details_screen.dart';
import '../../features/order/presentation/screens/track_order_screen.dart';
import '../../features/address/presentation/models/shipping_address.dart';
import '../../features/address/presentation/screens/add_address_screen.dart';
import '../../features/address/presentation/screens/addresses_screen.dart';
import '../../features/favorites/presentation/screens/favorites_screen.dart';
import '../../features/favorites/presentation/screens/product_list_screen.dart';
import '../../features/ai/presentation/scan.dart';
import '../../features/ai/presentation/screens/ai_chat_screen.dart';
import '../../features/ai/presentation/screens/ai_voice_screen.dart';
import '../../features/ai/presentation/screens/ai_welcome_screen.dart';
import '../../features/profile/presentation/screens/notification_prefs_screen.dart';
import 'app_routes.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => BlocProvider(
        create: (_) => SplashCubit()..start(),
        child: const SplashScreen(),
      ),
    ),
    GoRoute(
      path: AppRoutes.onboarding,
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: AppRoutes.createAccount,
      builder: (context, state) => const CreateAccountScreen(),
    ),
    GoRoute(
      path: AppRoutes.verification,
      // `extra` = the email/phone the code was sent to (sign-up), or
      // VerificationArgs (e.g. a password reset).
      builder: (context, state) => switch (state.extra) {
        final VerificationArgs args => VerificationScreen(
          destination: args.destination,
          purpose: args.purpose,
        ),
        final String destination => VerificationScreen(
          destination: destination,
        ),
        _ => const VerificationScreen(destination: ''),
      },
    ),
    GoRoute(
      path: AppRoutes.signIn,
      builder: (context, state) => const SignInScreen(),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: AppRoutes.resetPassword,
      // `extra` = the verified email/phone; without one, start over.
      redirect: (context, state) =>
          state.extra is String ? null : AppRoutes.forgotPassword,
      builder: (context, state) =>
          ResetPasswordScreen(account: state.extra! as String),
    ),
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.search,
      builder: (context, state) => const SearchScreen(),
    ),
    GoRoute(
      path: AppRoutes.notifications,
      // No notifications backend yet: live builds show the empty state
      // instead of the Figma placeholder feed.
      builder: (context, state) => LiveBackend.maybeOf(context) != null
          ? const NotificationsScreen(notifications: [])
          : const NotificationsScreen(),
    ),
    GoRoute(
      path: AppRoutes.productDetails,
      // `extra` = the Product to show; without one (e.g. deep link), go Home.
      redirect: (context, state) =>
          state.extra is Product ? null : AppRoutes.home,
      builder: (context, state) =>
          ProductDetailsScreen(product: state.extra! as Product),
    ),
    GoRoute(
      path: AppRoutes.checkout,
      // `extra` = a Product ("Buy now") or a CheckoutOrder (the cart);
      // without one, go Home.
      redirect: (context, state) =>
          state.extra is Product || state.extra is CheckoutOrder
          ? null
          : AppRoutes.home,
      builder: (context, state) => CheckoutScreen(
        order: switch (state.extra) {
          final CheckoutOrder order => order,
          final Product product => CheckoutOrder.single(product),
          _ => throw StateError('unreachable: redirected above'),
        },
      ),
    ),
    GoRoute(
      path: AppRoutes.cart,
      builder: (context, state) => const CartScreen(),
    ),
    GoRoute(
      path: AppRoutes.profile,
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: AppRoutes.personalInfo,
      builder: (context, state) => const PersonalInfoScreen(),
    ),
    GoRoute(
      path: AppRoutes.passwordSecurity,
      builder: (context, state) => const PasswordSecurityScreen(),
    ),
    GoRoute(
      path: AppRoutes.language,
      builder: (context, state) => const LanguageScreen(),
    ),
    GoRoute(
      path: AppRoutes.helpSupport,
      builder: (context, state) => const HelpSupportScreen(),
    ),
    GoRoute(
      path: AppRoutes.terms,
      builder: (context, state) => const TermsScreen(),
    ),
    GoRoute(
      path: AppRoutes.payment,
      // `extra` = the CheckoutOrder being paid for (optional).
      builder: (context, state) => PaymentMethodScreen(
        order: state.extra is CheckoutOrder
            ? state.extra! as CheckoutOrder
            : null,
      ),
    ),
    GoRoute(
      path: AppRoutes.orderSuccess,
      // `extra` = the PlacedOrder (or just the CheckoutOrder); optional.
      builder: (context, state) => switch (state.extra) {
        final PlacedOrder placed => OrderSuccessScreen(
          order: placed.order,
          placed: placed,
        ),
        final CheckoutOrder order => OrderSuccessScreen(order: order),
        _ => const OrderSuccessScreen(),
      },
    ),
    GoRoute(
      path: AppRoutes.paymentFailed,
      // `extra` = why the payment failed.
      builder: (context, state) => PaymentFailedScreen(
        reason: state.extra is String
            ? state.extra! as String
            : 'The payment didn’t go through.',
      ),
    ),
    GoRoute(
      path: AppRoutes.orderHistory,
      builder: (context, state) => const OrderHistoryScreen(),
    ),
    GoRoute(
      path: AppRoutes.ai,
      builder: (context, state) => const AiWelcomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.aiChat,
      // `extra` = AiChatArgs (e.g. a scanned photo); optional.
      builder: (context, state) => AiChatScreen(
        photoPath: state.extra is AiChatArgs
            ? (state.extra! as AiChatArgs).photoPath
            : null,
      ),
    ),
    GoRoute(
      path: AppRoutes.aiVoice,
      builder: (context, state) => const AiVoiceScreen(),
    ),
    GoRoute(
      path: AppRoutes.products,
      // `extra` = ProductListArgs; without them, go Home.
      redirect: (context, state) =>
          state.extra is ProductListArgs ? null : AppRoutes.home,
      builder: (context, state) =>
          ProductListScreen(args: state.extra! as ProductListArgs),
    ),
    GoRoute(
      path: AppRoutes.notificationPrefs,
      builder: (context, state) => const NotificationPrefsScreen(),
    ),
    GoRoute(
      path: AppRoutes.favorites,
      builder: (context, state) => const FavoritesScreen(),
    ),
    GoRoute(
      path: AppRoutes.addAddress,
      builder: (context, state) => const AddAddressScreen(),
    ),
    GoRoute(
      path: AppRoutes.editAddress,
      // `extra` = the ShippingAddress to edit; without one, list them.
      redirect: (context, state) =>
          state.extra is ShippingAddress ? null : AppRoutes.addresses,
      builder: (context, state) =>
          AddAddressScreen(initial: state.extra! as ShippingAddress),
    ),
    GoRoute(
      path: AppRoutes.addresses,
      builder: (context, state) => const AddressesScreen(),
    ),
    GoRoute(
      path: AppRoutes.orderDetails,
      // `extra` = the PlacedOrder; without one, show History.
      redirect: (context, state) =>
          state.extra is PlacedOrder ? null : AppRoutes.orderHistory,
      builder: (context, state) =>
          OrderDetailsScreen(order: state.extra! as PlacedOrder),
    ),
    GoRoute(
      path: AppRoutes.courierChat,
      // `extra` = the PlacedOrder whose courier to chat with.
      redirect: (context, state) =>
          state.extra is PlacedOrder ? null : AppRoutes.orderHistory,
      builder: (context, state) =>
          CourierChatScreen(order: state.extra! as PlacedOrder),
    ),
    GoRoute(
      path: AppRoutes.trackOrder,
      // `extra` = the PlacedOrder to track; without one, show History.
      redirect: (context, state) =>
          state.extra is PlacedOrder ? null : AppRoutes.orderHistory,
      builder: (context, state) =>
          TrackOrderScreen(order: state.extra! as PlacedOrder),
    ),
  ],
);
