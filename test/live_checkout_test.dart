import 'dart:convert';
import 'dart:math';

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
import 'package:roomora/core/backend/idempotency.dart';
import 'package:roomora/core/backend/live_backend.dart';
import 'package:roomora/core/backend/user_data_repository.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/primary_button.dart';
import 'package:roomora/features/address/presentation/cubit/address_book_cubit.dart';
import 'package:roomora/features/address/presentation/models/shipping_address.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:roomora/features/home/presentation/models/home_models.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/order/presentation/order_placement.dart';
import 'package:roomora/features/order/presentation/screens/order_details_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;
import 'package:supabase_flutter/supabase_flutter.dart'
    as sb
    show AuthClientOptions;

import 'helpers/fonts.dart';

const _base = 'https://api.test/v1';
const _userId = '99999999-9999-4999-8999-999999999999';
const _addressId = '44444444-4444-4444-8444-444444444444';
const _chairId = '11111111-1111-4111-8111-111111111111';
const _stoolId = '22222222-2222-4222-8222-222222222222';
final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

Product _product(String id, String name, num price) => Product.live(
  id: id,
  slug: name.toLowerCase().replaceAll(' ', '-'),
  name: name,
  price: price.toDouble(),
  currency: 'SAR',
  stockQuantity: 10,
  image: '',
);

final _chair = _product(_chairId, 'Ox eyes chair', 340.5);
final _stool = _product(_stoolId, 'Duplo stool', 99);

const _address = ShippingAddress(
  id: _addressId,
  label: 'Home',
  recipientName: 'Sara',
  phone: '+966500000000',
  countryCode: 'SA',
  city: 'Riyadh',
  street: 'King Fahd Rd',
);

/// An order as `POST /v1/orders` returns it on the merged backend.
Map<String, dynamic> _orderJson({
  String id = 'order-uuid-1',
  String status = 'placed',
  String paymentStatus = 'pending_cod',
  String? customerNote,
}) => {
  'id': id,
  'orderNumber': 'RM-261221-ABCDEF12',
  'status': status,
  'paymentMethod': 'cash_on_delivery',
  'paymentStatus': paymentStatus,
  'currency': 'SAR',
  'subtotal': 681,
  'discountTotal': 0,
  'deliveryFee': 25,
  'taxTotal': 0,
  'grandTotal': 706,
  'customerNote': customerNote,
  'shipping': {
    'recipientName': 'Sara',
    'phone': '+966500000000',
    'countryCode': 'SA',
    'city': 'Riyadh',
    'district': null,
    'street': 'King Fahd Rd',
    'building': null,
    'unit': null,
    'postalCode': null,
    'deliveryNotes': null,
  },
  'items': [
    {
      'productId': _chairId,
      'productName': 'Ox eyes chair',
      'unitPrice': 340.5,
      'quantity': 2,
      'lineTotal': 681,
      'imageUrl': 'https://cdn.test/products/ox/main.png',
    },
  ],
  'placedAt': '2026-12-21T10:00:00.000Z',
};

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

/// An unsigned JWT that expires in an hour; only its claims are read.
String _accessToken() {
  String part(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp = DateTime.now().add(const Duration(hours: 1));
  return '${part({'alg': 'HS256'})}.'
      '${part({'sub': _userId, 'role': 'authenticated', 'exp': exp.millisecondsSinceEpoch ~/ 1000})}'
      '.signature';
}

/// A live backend answering API calls with [handler]. With [signedIn], a
/// session is restored offline so the user counts as signed in.
Future<LiveBackend> _backend(
  MockClientHandler handler, {
  bool signedIn = true,
}) async {
  final supabase = SupabaseClient(
    'https://project.supabase.co',
    'sb_publishable_test',
    authOptions: const sb.AuthClientOptions(autoRefreshToken: false),
  );
  final token = _accessToken();
  if (signedIn) {
    await supabase.auth.recoverSession(
      jsonEncode({
        'access_token': token,
        'token_type': 'bearer',
        'expires_in': 3600,
        'refresh_token': 'refresh',
        'user': {
          'id': _userId,
          'aud': 'authenticated',
          'email': 'sara@example.com',
          'created_at': '2026-12-01T00:00:00Z',
          'app_metadata': <String, dynamic>{},
          'user_metadata': <String, dynamic>{},
        },
      }),
    );
  }
  final auth = AuthService(supabase.auth);
  final api = ApiClient(
    baseUrl: _base,
    accessToken: () => auth.accessToken,
    httpClient: MockClient(handler),
  );
  return LiveBackend(
    config: const AppConfig(
      supabaseUrl: 'https://project.supabase.co',
      supabasePublishableKey: 'sb_publishable_test',
      apiBaseUrl: _base,
    ),
    auth: auth,
    api: api,
    catalog: CatalogRepository(api),
    userData: UserDataRepository(supabase, api),
  );
}

void main() {
  group('Idempotency key', () {
    test('is a random version 4 UUID', () {
      final a = newIdempotencyKey();
      final b = newIdempotencyKey();
      expect(a, matches(_uuid));
      expect(b, matches(_uuid));
      expect(a, isNot(b));
      expect(newIdempotencyKey(Random(1)), newIdempotencyKey(Random(1)));
    });
  });

  group('UserDataRepository.placeOrder', () {
    test('sends only ids and quantities, with the idempotency key', () async {
      late http.Request seen;
      final backend = await _backend((request) async {
        seen = request;
        return _json(_orderJson(), 201);
      });
      final order = CheckoutOrder(
        lines: [
          OrderLine(product: _chair, quantity: 2),
          OrderLine(product: _stool),
        ],
        address: _address,
      );

      await backend.userData.placeOrder(order, idempotencyKey: 'key-1');

      expect(seen.method, 'POST');
      expect(seen.url.toString(), '$_base/orders');
      expect(seen.headers['Idempotency-Key'], 'key-1');
      expect(seen.headers['Authorization'], startsWith('Bearer '));
      expect(jsonDecode(seen.body), {
        'addressId': _addressId,
        'items': [
          {'productId': _chairId, 'quantity': 2},
          {'productId': _stoolId, 'quantity': 1},
        ],
      });
    });

    test('merges duplicate lines for the same product', () async {
      late http.Request seen;
      final backend = await _backend((request) async {
        seen = request;
        return _json(_orderJson(), 201);
      });
      await backend.userData.placeOrder(
        CheckoutOrder(
          lines: [
            OrderLine(product: _chair, quantity: 2),
            OrderLine(product: _chair, quantity: 3),
          ],
          address: _address,
        ),
        idempotencyKey: 'key-1',
      );
      expect((jsonDecode(seen.body) as Map)['items'], [
        {'productId': _chairId, 'quantity': 5},
      ]);
    });

    test('maps the API order with server totals and COD', () {
      final placed = UserDataRepository.orderFromApi(_orderJson());
      expect(placed.id, 'order-uuid-1');
      expect(placed.isServerOrder, isTrue);
      expect(placed.paidWith, 'Cash on delivery');
      expect(placed.server!.orderNumber, 'RM-261221-ABCDEF12');
      expect(placed.server!.grandTotal, 706);
      expect(placed.server!.deliveryFee, 25);
      expect(placed.server!.currency, 'SAR');
      final line = placed.order.lines.single;
      expect(line.product.id, _chairId);
      expect(line.product.price, 340.5);
      expect(line.quantity, 2);
      expect(line.product.image, 'https://cdn.test/products/ox/main.png');
      expect(placed.order.address.city, 'Riyadh');
    });
  });

  group('Customer note', () {
    test('is sent trimmed, and left out when blank', () async {
      final bodies = <Map<String, dynamic>>[];
      final backend = await _backend((request) async {
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return _json(_orderJson(), 201);
      });
      final order = CheckoutOrder(
        lines: [OrderLine(product: _chair)],
        address: _address,
      );

      await backend.userData.placeOrder(
        order.withNote('  Call before delivery  '),
        idempotencyKey: 'key-1',
      );
      await backend.userData.placeOrder(
        order.withNote('   '),
        idempotencyKey: 'key-2',
      );

      expect(bodies[0]['customerNote'], 'Call before delivery');
      expect(bodies[1].containsKey('customerNote'), isFalse);
    });

    test('a new note is a different order (new idempotency key)', () {
      final order = CheckoutOrder(lines: [OrderLine(product: _chair)]);
      expect(order.withNote('Gate 2'), isNot(order));
      expect(order.withNote('Gate 2').withAddress(_address).note, 'Gate 2');
    });
  });

  group('Server order payment status and note', () {
    test('are mapped from the API', () {
      final placed = UserDataRepository.orderFromApi(
        _orderJson(paymentStatus: 'collected_cod', customerNote: 'Gate 2'),
      );
      expect(placed.server!.paymentStatus, 'collected_cod');
      expect(placed.server!.paymentStatusLabel, 'Paid in cash');
      expect(placed.server!.customerNote, 'Gate 2');
    });

    test('labels every payment status for customers', () {
      String label(String payment, {String status = 'placed'}) =>
          UserDataRepository.orderFromApi(
            _orderJson(status: status, paymentStatus: payment),
          ).server!.paymentStatusLabel;
      expect(label('pending_cod'), 'Pay on delivery');
      expect(label('pending_cod', status: 'cancelled'), 'Not charged');
      expect(label('collected_cod'), 'Paid in cash');
      expect(label('waived'), 'No payment due');
      expect(label('refunded'), 'Refunded');
    });
  });

  group('Server order cancellation', () {
    test('placed and confirmed orders can be cancelled, later ones not', () {
      final now = DateTime(2026, 12, 27);
      bool can(String status) => UserDataRepository.orderFromApi(
        _orderJson(status: status),
      ).canCancelAt(now);
      expect(can('placed'), isTrue);
      expect(can('confirmed'), isTrue);
      for (final status in [
        'processing',
        'shipped',
        'delivered',
        'cancelled',
      ]) {
        expect(can(status), isFalse, reason: status);
      }
    });

    test('cancelOrder posts to the order and maps the reply', () async {
      late http.Request seen;
      final backend = await _backend((request) async {
        seen = request;
        return _json(_orderJson(status: 'cancelled'));
      });

      final updated = await backend.userData.cancelOrder('order-uuid-1');

      expect(seen.method, 'POST');
      expect(seen.url.toString(), '$_base/orders/order-uuid-1/cancel');
      expect(seen.headers['Authorization'], startsWith('Bearer '));
      expect(updated.server!.status, 'cancelled');
      expect(updated.isCancelled, isTrue);
    });

    test('OrdersCubit only cancels server orders through the API', () async {
      final a = UserDataRepository.orderFromApi(_orderJson(id: 'a'));
      final b = UserDataRepository.orderFromApi(_orderJson(id: 'b'));
      final orders = OrdersCubit(initial: [a, b]);

      expect(orders.cancel('a'), isFalse);
      expect(orders.byId('a')!.server!.status, 'placed');

      orders.updateServerOrder(
        UserDataRepository.orderFromApi(
          _orderJson(id: 'a', status: 'cancelled'),
        ),
      );
      expect([for (final o in orders.state) o.id], ['a', 'b']);
      expect(orders.byId('a')!.isCancelled, isTrue);
      await orders.close();
    });
  });

  group('OrdersCubit.addServerOrder', () {
    test('adds newest first and replaces a repeated order', () async {
      final orders = OrdersCubit();
      final first = UserDataRepository.orderFromApi(_orderJson(id: 'a'));
      final second = UserDataRepository.orderFromApi(_orderJson(id: 'b'));
      orders
        ..addServerOrder(first)
        ..addServerOrder(second)
        ..addServerOrder(first);
      expect([for (final o in orders.state) o.id], ['a', 'b']);
      await orders.close();
    });
  });

  group('checkoutErrorMessage', () {
    final order = CheckoutOrder(
      lines: [OrderLine(product: _chair, quantity: 3)],
      address: _address,
    );
    ApiException error(String code, {int status = 400, Object? details}) =>
        ApiException(
          code: code,
          message: 'server text',
          statusCode: status,
          details: details,
        );

    test('names the product and what is left', () {
      expect(
        checkoutErrorMessage(
          error(
            'OUT_OF_STOCK',
            status: 409,
            details: {'productId': _chairId, 'requested': 3, 'available': 1},
          ),
          order,
        ),
        'Only 1 left of Ox eyes chair. Lower the quantity and try again.',
      );
      expect(
        checkoutErrorMessage(
          error(
            'OUT_OF_STOCK',
            status: 409,
            details: {'productId': _chairId, 'available': 0},
          ),
          order,
        ),
        contains('Ox eyes chair is out of stock'),
      );
      expect(
        checkoutErrorMessage(
          error(
            'PRODUCT_UNAVAILABLE',
            status: 422,
            details: {'productId': _chairId},
          ),
          order,
        ),
        contains('Ox eyes chair is no longer available'),
      );
    });

    test('says a lost response can be retried safely', () {
      for (final e in [
        error('NETWORK_ERROR', status: 0),
        error('TIMEOUT', status: 0),
        error('INTERNAL_SERVER_ERROR', status: 500),
      ]) {
        expect(isUncertainCheckoutFailure(e), isTrue);
        expect(
          checkoutErrorMessage(e, order),
          contains('won’t be placed twice'),
        );
      }
      expect(isUncertainCheckoutFailure(error('OUT_OF_STOCK')), isFalse);
    });

    test('never shows raw server text for known codes', () {
      for (final code in [
        'ADDRESS_NOT_FOUND',
        'VALIDATION_ERROR',
        'OUT_OF_STOCK',
      ]) {
        expect(
          checkoutErrorMessage(error(code), order),
          isNot(contains('server text')),
        );
      }
    });
  });

  group('Live checkout screen', () {
    setUpAll(loadPoppins);

    late List<http.Request> requests;
    late OrdersCubit orders;

    Future<void> pump(
      WidgetTester tester, {
      required List<http.Response Function()> replies,
      List<ShippingAddress> addresses = const [_address],
      bool signedIn = true,
    }) async {
      tester.view.physicalSize = const Size(428, 926);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      requests = [];
      orders = OrdersCubit();
      addTearDown(orders.close);
      var call = 0;
      final backend = await tester.runAsync(
        () => _backend((request) async {
          requests.add(request);
          final reply =
              replies[call < replies.length ? call : replies.length - 1];
          call++;
          return reply();
        }, signedIn: signedIn),
      );
      final router = GoRouter(
        initialLocation: AppRoutes.checkout,
        routes: [
          GoRoute(
            path: AppRoutes.checkout,
            builder: (_, __) => CheckoutScreen(
              order: CheckoutOrder(
                lines: [OrderLine(product: _chair, quantity: 2)],
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.orderSuccess,
            builder: (_, state) => Scaffold(
              body: Text('Success ${(state.extra! as PlacedOrder).id}'),
            ),
          ),
          GoRoute(
            path: AppRoutes.signIn,
            builder: (_, __) => const Scaffold(body: Text('Sign in page')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        RepositoryProvider<LiveBackend>.value(
          value: backend!,
          child: MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => CartCubit()),
              BlocProvider.value(value: orders),
              BlocProvider(create: (_) => AddressBookCubit(addresses)),
            ],
            child: ScreenUtilInit(
              designSize: RoomoraApp.designSize,
              builder: (_, __) => MaterialApp.router(
                theme: AppTheme.light,
                routerConfig: router,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> placeOrder(WidgetTester tester) async {
      await tester.runAsync(() async {
        await tester.tap(find.widgetWithText(PrimaryButton, 'Place Order'));
        // Let the mocked HTTP call complete.
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
    }

    /// The floating snackbar sits over the footer button until it has gone.
    Future<void> dismissMessage(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    }

    testWidgets('shows cash on delivery and places the order', (tester) async {
      await pump(tester, replies: [() => _json(_orderJson(), 201)]);

      expect(find.text('Cash on delivery'), findsOneWidget);
      expect(find.text('Set by the store'), findsWidgets);

      await placeOrder(tester);

      expect(requests, hasLength(1));
      final key = requests.single.headers['Idempotency-Key'];
      expect(key, matches(_uuid));
      expect(find.text('Success order-uuid-1'), findsOneWidget);
      expect(orders.state.single.server!.grandTotal, 706);
    });

    testWidgets('a lost response is retried with the same idempotency key', (
      tester,
    ) async {
      await pump(
        tester,
        replies: [
          () => throw http.ClientException('connection reset'),
          () => _json(_orderJson(), 201),
        ],
      );

      await placeOrder(tester);
      expect(find.textContaining('won’t be placed twice'), findsOneWidget);
      expect(orders.state, isEmpty);

      await dismissMessage(tester);
      await placeOrder(tester);

      expect(requests, hasLength(2));
      expect(
        requests[1].headers['Idempotency-Key'],
        requests[0].headers['Idempotency-Key'],
      );
      expect(find.text('Success order-uuid-1'), findsOneWidget);
    });

    testWidgets('changing the order uses a new idempotency key', (
      tester,
    ) async {
      await pump(
        tester,
        replies: [
          () => _json({
            'error': {
              'code': 'OUT_OF_STOCK',
              'message': 'x',
              'details': {
                'productId': _chairId,
                'requested': 2,
                'available': 1,
              },
            },
          }, 409),
          () => _json(_orderJson(), 201),
        ],
      );

      await placeOrder(tester);
      expect(
        find.text(
          'Only 1 left of Ox eyes chair. Lower the quantity and try again.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('Decrease quantity').first);
      await dismissMessage(tester);
      await placeOrder(tester);

      expect(requests, hasLength(2));
      expect(jsonDecode(requests[1].body)['items'], [
        {'productId': _chairId, 'quantity': 1},
      ]);
      expect(
        requests[1].headers['Idempotency-Key'],
        isNot(requests[0].headers['Idempotency-Key']),
      );
    });

    testWidgets('without an address nothing is sent', (tester) async {
      await pump(
        tester,
        replies: [() => _json(_orderJson(), 201)],
        addresses: const [],
      );
      expect(find.text('Add a delivery address'), findsOneWidget);

      await tester.tap(find.widgetWithText(PrimaryButton, 'Place Order'));
      await tester.pumpAndSettle();

      expect(requests, isEmpty);
      expect(orders.state, isEmpty);
    });

    testWidgets('guests are sent to sign in, nothing is sent', (tester) async {
      await pump(
        tester,
        replies: [() => _json(_orderJson(), 201)],
        signedIn: false,
      );

      await tester.tap(find.widgetWithText(PrimaryButton, 'Place Order'));
      await tester.pumpAndSettle();

      expect(requests, isEmpty);
      expect(find.text('Sign in page'), findsOneWidget);
    });

    testWidgets('the customer note is sent with the order', (tester) async {
      await pump(tester, replies: [() => _json(_orderJson(), 201)]);

      final note = find.widgetWithText(
        TextField,
        'e.g. Please call before delivery',
      );
      await tester.ensureVisible(note);
      await tester.enterText(note, 'Leave it with the doorman');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await placeOrder(tester);

      expect(requests, hasLength(1));
      expect(
        jsonDecode(requests.single.body)['customerNote'],
        'Leave it with the doorman',
      );
    });
  });

  group('Live order details', () {
    setUpAll(loadPoppins);

    late List<http.Request> requests;
    late OrdersCubit orders;

    Future<void> pump(
      WidgetTester tester, {
      required PlacedOrder order,
      required http.Response Function() reply,
    }) async {
      tester.view.physicalSize = const Size(428, 926);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      requests = [];
      orders = OrdersCubit(initial: [order]);
      addTearDown(orders.close);
      final backend = await tester.runAsync(
        () => _backend((request) async {
          requests.add(request);
          return reply();
        }),
      );
      await tester.pumpWidget(
        RepositoryProvider<LiveBackend>.value(
          value: backend!,
          child: MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => CartCubit()),
              BlocProvider.value(value: orders),
            ],
            child: ScreenUtilInit(
              designSize: RoomoraApp.designSize,
              builder: (_, __) => MaterialApp(
                theme: AppTheme.light,
                home: OrderDetailsScreen(order: order),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> cancel(WidgetTester tester) async {
      await tester.tap(find.text('Cancel Order'));
      await tester.pumpAndSettle();
      // The confirm sheet's destructive button.
      await tester.runAsync(() async {
        await tester.tap(find.text('Cancel Order').last);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
    }

    testWidgets('shows payment status and note; cancels a placed order', (
      tester,
    ) async {
      await pump(
        tester,
        order: UserDataRepository.orderFromApi(
          _orderJson(customerNote: 'Gate 2'),
        ),
        reply: () => _json(_orderJson(status: 'cancelled')),
      );
      expect(find.text('Cash on delivery · Pay on delivery'), findsOneWidget);
      expect(find.text('Gate 2'), findsOneWidget);

      await cancel(tester);

      expect(requests.single.url.path, '/v1/orders/order-uuid-1/cancel');
      expect(orders.state.single.server!.status, 'cancelled');
      expect(find.text('Cash on delivery · Not charged'), findsOneWidget);
      expect(find.text('Cancel Order'), findsNothing);
      expect(find.text('Buy Again'), findsOneWidget);
    });

    testWidgets('explains when the store already started preparing it', (
      tester,
    ) async {
      await pump(
        tester,
        order: UserDataRepository.orderFromApi(_orderJson()),
        reply: () => _json({
          'error': {
            'code': 'ORDER_NOT_CANCELLABLE',
            'message': 'x',
            'details': {'status': 'processing'},
          },
        }, 409),
      );

      await cancel(tester);

      expect(find.textContaining('already started preparing'), findsOneWidget);
      expect(orders.state.single.server!.status, 'placed');
    });

    testWidgets('a processing order offers no cancel button', (tester) async {
      await pump(
        tester,
        order: UserDataRepository.orderFromApi(
          _orderJson(status: 'processing'),
        ),
        reply: () => _json(_orderJson()),
      );
      expect(find.text('Cancel Order'), findsNothing);
      expect(find.textContaining('being prepared'), findsOneWidget);
    });
  });
}
