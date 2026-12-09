import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/order/presentation/courier_contact.dart';
import 'package:roomora/features/order/presentation/cubit/courier_chat_cubit.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/order/presentation/screens/courier_chat_screen.dart';
import 'package:roomora/features/order/presentation/screens/track_order_screen.dart';

import 'helpers/fonts.dart';

final _placed = DateTime(2026, 12, 9, 14, 50);

Future<CourierChatCubit> _pumpTrack(WidgetTester tester) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  var now = _placed;
  final orders = OrdersCubit(clock: () => now);
  addTearDown(orders.close);
  final order = orders.place(CheckoutOrder.single(HomeCatalog.cartSeed[4]));
  now = _placed.add(const Duration(minutes: 35));
  final chat = CourierChatCubit();
  addTearDown(chat.close);
  final router = GoRouter(
    initialLocation: AppRoutes.trackOrder,
    initialExtra: order,
    routes: [
      GoRoute(
        path: AppRoutes.trackOrder,
        builder: (_, s) => TrackOrderScreen(order: s.extra! as PlacedOrder),
      ),
      GoRoute(
        path: AppRoutes.courierChat,
        builder: (_, s) => CourierChatScreen(order: s.extra! as PlacedOrder),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: orders),
        BlocProvider.value(value: chat),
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
  return chat;
}

void main() {
  setUpAll(loadPoppins);

  test('CourierChatCubit: one greeting; blank messages ignored', () {
    final chat = CourierChatCubit();
    chat.start('o1', courierName: 'James', at: _placed);
    chat.start('o1', courierName: 'James', at: _placed);
    expect(chat.thread('o1'), hasLength(1));
    expect(chat.thread('o1').single.fromCourier, isTrue);
    chat.send('o1', '   ', at: _placed);
    expect(chat.thread('o1'), hasLength(1));
    chat.send('o1', ' Leave it at the door ', at: _placed);
    expect(chat.thread('o1').last.text, 'Leave it at the door');
    expect(chat.thread('o2'), isEmpty);
  });

  testWidgets('Chat: greeting, send, scripted reply, thread kept', (
    tester,
  ) async {
    final chat = await _pumpTrack(tester);
    await tester.tap(find.bySemanticsLabel('Message James'));
    await tester.pumpAndSettle();
    expect(find.byType(CourierChatScreen), findsOneWidget);
    expect(find.text(CourierChatCubit.greeting('James')), findsOneWidget);
    expect(find.text('02:50 PM'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Leave it at the door');
    await tester.tap(find.bySemanticsLabel('Send message'));
    await tester.pumpAndSettle();
    expect(find.text('Leave it at the door'), findsOneWidget);
    expect(find.text(CourierChatCubit.autoReply), findsNothing);

    await tester.pump(CourierChatScreen.replyDelay);
    await tester.pumpAndSettle();
    expect(find.text(CourierChatCubit.autoReply), findsOneWidget);

    // Leaving and coming back keeps the conversation.
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Message James'));
    await tester.pumpAndSettle();
    expect(chat.thread(chat.state.keys.single), hasLength(3));
    expect(find.text('Leave it at the door'), findsOneWidget);
  });

  group('Call', () {
    late PhoneLauncher original;
    setUp(() => original = CourierContact.launcher);
    tearDown(() => CourierContact.launcher = original);

    testWidgets('dials the courier', (tester) async {
      Uri? dialed;
      CourierContact.launcher = (uri) async {
        dialed = uri;
        return true;
      };
      await _pumpTrack(tester);
      await tester.tap(find.bySemanticsLabel('Call James'));
      await tester.pumpAndSettle();
      expect(dialed, Uri(scheme: 'tel', path: CourierContact.demoPhone));
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('shows the number where calling is unavailable', (
      tester,
    ) async {
      CourierContact.launcher = (_) async => throw Exception('no dialer');
      await _pumpTrack(tester);
      await tester.tap(find.bySemanticsLabel('Call James'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(CourierContact.demoPhoneDisplay),
        findsOneWidget,
      );
    });
  });

  testWidgets('Courier chat matches golden', (tester) async {
    await _pumpTrack(tester);
    await tester.tap(find.bySemanticsLabel('Message James'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Leave it at the door');
    await tester.tap(find.bySemanticsLabel('Send message'));
    await tester.pump(CourierChatScreen.replyDelay);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(CourierChatScreen),
      matchesGoldenFile('goldens/courier_chat.png'),
    );
  });
}
