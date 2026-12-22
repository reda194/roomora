import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/backend/api_client.dart';
import 'package:roomora/core/backend/app_config.dart';
import 'package:roomora/core/backend/auth_service.dart';
import 'package:roomora/core/backend/catalog_repository.dart';
import 'package:roomora/core/backend/live_backend.dart';
import 'package:roomora/core/backend/user_data_repository.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/primary_button.dart';
import 'package:roomora/core/utils/currency.dart';
import 'package:roomora/features/address/presentation/cubit/address_book_cubit.dart';
import 'package:roomora/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:roomora/features/checkout/presentation/models/checkout_order.dart';
import 'package:roomora/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:roomora/features/filter/presentation/models/filter_criteria.dart';
import 'package:roomora/features/home/presentation/cubit/catalog_cubit.dart';
import 'package:roomora/features/home/presentation/models/home_models.dart';
import 'package:roomora/features/order/presentation/cubit/orders_cubit.dart';
import 'package:roomora/features/product/presentation/screens/product_details_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;
import 'package:supabase_flutter/supabase_flutter.dart'
    as sb
    show AuthClientOptions;

import 'helpers/fonts.dart';

const _base = 'https://api.test/v1';

/// A backend product as `GET /v1/products` returns it.
Map<String, dynamic> _productJson({
  String id = '11111111-1111-4111-8111-111111111111',
  String slug = 'ox-eyes-chair',
  String name = 'Ox eyes chair',
  num price = 160,
  int? stock = 3,
  bool featured = false,
  String categoryId = 'cat-armchairs',
}) => {
  'id': id,
  'categoryId': categoryId,
  'name': name,
  'slug': slug,
  'description': null,
  'brand': null,
  'material': null,
  'price': price,
  'compareAtPrice': null,
  'currency': 'SAR',
  if (stock != null) 'stockQuantity': stock,
  'isFeatured': featured,
  'images': [
    {
      'id': 'img-grid',
      'storagePath': 'products/$slug/grid.png',
      'url': 'https://cdn.test/products/$slug/grid.png',
      'altText': name,
      'displayOrder': 1,
    },
    {
      'id': 'img-main',
      'storagePath': 'products/$slug/main.png',
      'url': 'https://cdn.test/products/$slug/main.png',
      'altText': name,
      'displayOrder': 0,
    },
  ],
};

Map<String, dynamic> _page(List<Map<String, dynamic>> data) => {
  'data': data,
  'pagination': {
    'page': 1,
    'pageSize': 100,
    'totalItems': data.length,
    'totalPages': 1,
  },
};

const _categories = [
  {'id': 'cat-armchairs', 'slug': 'armchairs', 'name': 'Armchairs'},
  {'id': 'cat-stools', 'slug': 'stools', 'name': 'Stools'},
];

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

ApiClient _api(MockClientHandler handler, {String? token}) => ApiClient(
  baseUrl: _base,
  accessToken: () => token,
  httpClient: MockClient(handler),
);

/// A legacy JWT-shaped key whose payload has the given role (unsigned —
/// only the role claim matters to the check).
String _jwtWithRole(String role) {
  String part(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.${part({'role': role})}.signature';
}

void main() {
  group('AppConfig', () {
    AppConfig config({String key = 'sb_publishable_abc'}) => AppConfig(
      supabaseUrl: 'https://project.supabase.co',
      supabasePublishableKey: key,
      apiBaseUrl: _base,
    );

    test('accepts a publishable key', () {
      expect(config().validate(), isNull);
      expect(config(key: _jwtWithRole('anon')).validate(), isNull);
    });

    test('rejects service-role and secret keys without echoing them', () {
      final serviceRole = _jwtWithRole('service_role');
      final problem = config(key: serviceRole).validate();
      expect(problem, contains('secret/service-role'));
      expect(problem, isNot(contains(serviceRole)));
      expect(config(key: 'sb_secret_xyz').validate(), isNotNull);
    });

    test('rejects missing or relative URLs and bad country codes', () {
      expect(
        const AppConfig(
          supabaseUrl: 'https://p.supabase.co',
          supabasePublishableKey: 'sb_publishable_abc',
          apiBaseUrl: '/v1',
        ).validate(),
        contains('API_BASE_URL'),
      );
      expect(
        const AppConfig(
          supabaseUrl: 'https://p.supabase.co',
          supabasePublishableKey: 'sb_publishable_abc',
          apiBaseUrl: _base,
          countryCode: 'sa',
        ).validate(),
        contains('DELIVERY_COUNTRY_CODE'),
      );
    });
  });

  group('ApiClient', () {
    test('maps the backend error envelope', () async {
      final api = _api(
        (_) async => _json({
          'error': {
            'code': 'PRODUCT_NOT_FOUND',
            'message': 'Product not found',
          },
          'requestId': 'req-1',
        }, 404),
      );
      await expectLater(
        api.get('products/x'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.code, 'code', 'PRODUCT_NOT_FOUND')
              .having((e) => e.isNotFound, 'isNotFound', true)
              .having((e) => e.requestId, 'requestId', 'req-1'),
        ),
      );
    });

    test('server errors and network failures get safe messages', () async {
      final api500 = _api(
        (_) async => _json({
          'error': {'code': 'INTERNAL', 'message': 'stack trace here'},
        }, 500),
      );
      await expectLater(
        api500.get('products'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.userMessage,
            'userMessage',
            isNot(contains('stack')),
          ),
        ),
      );
      final offline = _api((_) async => throw http.ClientException('down'));
      await expectLater(
        offline.get('products'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'NETWORK_ERROR'),
        ),
      );
    });

    test('sends the bearer token and drops empty query values', () async {
      late http.Request seen;
      final api = _api((request) async {
        seen = request;
        return _json(_page([]));
      }, token: 'user-token');
      await api.get('products', query: {'q': '', 'sort': 'newest', 'x': null});
      expect(seen.headers['Authorization'], 'Bearer user-token');
      expect(seen.url.queryParameters, {'sort': 'newest'});
    });

    test(
      'authenticated calls without a session fail before the network',
      () async {
        var called = false;
        final api = _api((_) async {
          called = true;
          return _json({});
        });
        await expectLater(
          api.get('me', authenticated: true),
          throwsA(
            isA<ApiException>().having((e) => e.isUnauthorized, '401', true),
          ),
        );
        expect(called, isFalse);
      },
    );

    test('POST sends JSON, the token and extra headers', () async {
      late http.Request seen;
      final api = _api((request) async {
        seen = request;
        return _json({'id': 'order-1'}, 201);
      }, token: 'user-token');
      final result = await api.post(
        'orders',
        body: {
          'items': [
            {'productId': 'p1', 'quantity': 2},
          ],
        },
        headers: {'Idempotency-Key': 'key-1'},
        authenticated: true,
      );
      expect(result, {'id': 'order-1'});
      expect(seen.method, 'POST');
      expect(seen.url.toString(), '$_base/orders');
      expect(seen.headers['Authorization'], 'Bearer user-token');
      expect(seen.headers['Idempotency-Key'], 'key-1');
      expect(seen.headers['Content-Type'], startsWith('application/json'));
      expect(jsonDecode(seen.body), {
        'items': [
          {'productId': 'p1', 'quantity': 2},
        ],
      });
    });

    test('DELETE with 204 No Content resolves to an empty map', () async {
      late http.Request seen;
      final api = _api((request) async {
        seen = request;
        return http.Response('', 204);
      }, token: 'user-token');
      expect(await api.delete('me', authenticated: true), isEmpty);
      expect(seen.method, 'DELETE');
      expect(seen.url.toString(), '$_base/me');
    });

    test('keeps error details and maps the merged API codes', () async {
      final api = _api(
        (_) async => _json({
          'error': {
            'code': 'OUT_OF_STOCK',
            'message': 'Not enough stock for a product in the order',
            'details': {'productId': 'p1', 'requested': 3, 'available': 1},
          },
        }, 409),
      );
      await expectLater(
        api.post('orders', body: const {}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.code, 'code', 'OUT_OF_STOCK')
              .having((e) => e.statusCode, 'status', 409)
              .having((e) => e.details, 'details', {
                'productId': 'p1',
                'requested': 3,
                'available': 1,
              }),
        ),
      );
      const unavailable = ApiException(
        code: 'DATA_SOURCE_UNAVAILABLE',
        message: 'The data source is not configured',
        statusCode: 503,
      );
      expect(unavailable.userMessage, contains('temporarily unavailable'));
      const limited = ApiException(
        code: 'RATE_LIMITED',
        message: 'ThrottlerException',
        statusCode: 429,
      );
      expect(limited.userMessage, contains('Too many requests'));
    });
  });

  group('CatalogRepository', () {
    test('parses SAR price, stock, slug and ordered images', () {
      final repo = CatalogRepository(_api((_) async => _json({})));
      final p = repo.parseProduct(_productJson());
      expect(p.isLive, isTrue);
      expect(p.currency, 'SAR');
      expect(p.price, 160);
      expect(p.stockQuantity, 3);
      expect(p.slug, 'ox-eyes-chair');
      expect(p.image, endsWith('/main.png')); // displayOrder 0
      expect(p.gridImage, endsWith('/grid.png')); // displayOrder 1
      expect(p.formattedPrice, 'SAR 160.00');
      expect(p.rating, isNull, reason: 'no fabricated reviews');
      expect(p.seller, isNull, reason: 'no fabricated seller');
      expect(p.displayDescription, isEmpty, reason: 'no placeholder copy');
    });

    test('a product without stock data is treated as out of stock', () {
      final repo = CatalogRepository(_api((_) async => _json({})));
      final p = repo.parseProduct(_productJson(stock: null));
      expect(p.stockQuantity, 0);
      expect(p.isInStock, isFalse);
    });
  });

  group('CatalogRepository query limits', () {
    test('cuts long searches and swaps a reversed price range', () async {
      late Uri seen;
      final repo = CatalogRepository(
        _api((request) async {
          seen = request.url;
          return _json(_page([]));
        }),
      );
      await repo.products(
        query: '  ${'a' * 150}  ',
        minPrice: 500,
        maxPrice: 100,
      );
      expect(seen.queryParameters['q'], 'a' * CatalogRepository.maxQueryLength);
      expect(seen.queryParameters['minPrice'], '100.0');
      expect(seen.queryParameters['maxPrice'], '500.0');
    });

    test('leaves valid input untouched', () async {
      late Uri seen;
      final repo = CatalogRepository(
        _api((request) async {
          seen = request.url;
          return _json(_page([]));
        }),
      );
      await repo.products(query: '50%_off', minPrice: 10, maxPrice: 20);
      expect(seen.queryParameters['q'], '50%_off');
      expect(seen.queryParameters['minPrice'], '10.0');
      expect(seen.queryParameters['maxPrice'], '20.0');
    });
  });

  group('CatalogCubit (live)', () {
    test('loads categories, products and featured from the API', () async {
      final cubit = CatalogCubit.live(
        CatalogRepository(
          _api((request) async {
            if (request.url.path.endsWith('categories')) {
              return _json(_page(_categories));
            }
            return _json(
              _page([
                _productJson(featured: true),
                _productJson(
                  id: 'p2',
                  slug: 'bar-stool',
                  categoryId: 'cat-stools',
                ),
              ]),
            );
          }),
        ),
      );
      await cubit.load();
      expect(cubit.state.status, CatalogStatus.ready);
      expect(cubit.state.all, hasLength(2));
      expect(cubit.state.featured.single.slug, 'ox-eyes-chair');
      expect(cubit.state.currency, 'SAR');
      expect(cubit.byId('ox-eyes-chair')?.id, isNotNull, reason: 'slug lookup');
      expect(cubit.state.all.last.category, CategoryKind.stool);
      await cubit.close();
    });

    test('a failed load reports a retryable error, never demo data', () async {
      final cubit = CatalogCubit.live(
        CatalogRepository(_api((_) async => throw http.ClientException('x'))),
      );
      await cubit.load();
      expect(cubit.state.status, CatalogStatus.failed);
      expect(cubit.state.error, contains('connection'));
      expect(cubit.state.all, isEmpty);
      await cubit.close();
    });

    test(
      'filters several categories with one request each, deduplicated',
      () async {
        final requested = <String?>[];
        final cubit = CatalogCubit.live(
          CatalogRepository(
            _api((request) async {
              if (request.url.path.endsWith('categories')) {
                return _json(_page(_categories));
              }
              final query = request.url.queryParameters;
              requested.add(query['categoryId']);
              if (query['categoryId'] != null) {
                expect(query['minPrice'], '100.0');
                expect(query['maxPrice'], '400.0');
              }
              return _json(_page([_productJson()]));
            }),
          ),
        );
        await cubit.load();
        requested.clear();
        final results = await cubit.filtered(
          min: 100,
          max: 400,
          categories: {'Armchairs', 'Stools'},
        );
        expect(requested, unorderedEquals(['cat-armchairs', 'cat-stools']));
        expect(results, hasLength(1));
        await cubit.close();
      },
    );
  });

  group('Money and price filter', () {
    test('formats USD as designed and other currencies by code', () {
      expect(formatMoney(172, 'USD'), '\$172.00');
      expect(formatMoney(172, 'SAR'), 'SAR 172.00');
      expect(currencyPrefix('SAR'), 'SAR ');
    });

    test('live price domain spans the catalog, rounded up to 100', () {
      final d = PriceDomain.forPrices([115, 340, 185], 'SAR');
      expect(d.max, 400);
      expect(d.currency, 'SAR');
      expect(PriceDomain.forPrices(const [], 'SAR').max, 100);
    });

    test('UserDataRepository.splitName', () {
      expect(UserDataRepository.splitName('Arlene Mc Coy'), (
        'Arlene',
        'Mc Coy',
      ));
      expect(UserDataRepository.splitName(' Reda '), ('Reda', ''));
    });
  });

  group('Live screens never fake stock or orders', () {
    setUpAll(loadPoppins);

    final liveProduct = Product.live(
      id: '11111111-1111-4111-8111-111111111111',
      slug: 'ox-eyes-chair',
      name: 'Ox eyes chair',
      price: 160,
      currency: 'SAR',
      stockQuantity: 0,
      image: '',
    );

    LiveBackend backend() {
      final supabase = SupabaseClient(
        'https://project.supabase.co',
        'sb_publishable_test',
        authOptions: const sb.AuthClientOptions(autoRefreshToken: false),
      );
      final api = _api((_) async => _json(_page([])));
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

    Future<void> pump(
      WidgetTester tester,
      Widget home,
      OrdersCubit orders,
    ) async {
      tester.view.physicalSize = const Size(428, 926);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepositoryProvider<LiveBackend>.value(
          value: backend(),
          child: MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => CartCubit()),
              BlocProvider.value(value: orders),
              BlocProvider(create: (_) => AddressBookCubit(const [])),
            ],
            child: ScreenUtilInit(
              designSize: RoomoraApp.designSize,
              builder: (_, __) =>
                  MaterialApp(theme: AppTheme.light, home: home),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('out-of-stock product: no Add to Cart, real stock shown', (
      tester,
    ) async {
      final orders = OrdersCubit();
      await pump(tester, ProductDetailsScreen(product: liveProduct), orders);
      expect(find.text('Out of stock'), findsOneWidget);
      expect(find.text('Out of Stock'), findsOneWidget); // disabled button
      expect(find.text('Jane Cooper'), findsNothing); // no fake seller
      expect(find.textContaining('Review'), findsNothing); // no fake rating
      expect(find.text('SAR 160.00'), findsOneWidget);
      await orders.close();
    });

    testWidgets('checkout: cash on delivery, totals left to the server', (
      tester,
    ) async {
      final orders = OrdersCubit();
      final inStock = Product.live(
        id: liveProduct.id,
        slug: liveProduct.slug!,
        name: liveProduct.name,
        price: 160,
        currency: 'SAR',
        stockQuantity: 5,
        image: '',
      );
      await pump(
        tester,
        CheckoutScreen(order: CheckoutOrder.single(inStock)),
        orders,
      );
      // No Figma sample address in live builds.
      expect(find.text('Add a delivery address'), findsOneWidget);
      // Delivery and total are left to the server.
      expect(find.text('Set by the store'), findsWidgets);
      // The only payment method the backend takes; no card flow.
      expect(find.text('Cash on delivery'), findsOneWidget);
      expect(find.widgetWithText(PrimaryButton, 'Place Order'), findsOneWidget);
      expect(orders.state, isEmpty, reason: 'nothing ordered until tapped');
      // Placing orders is covered in live_checkout_test.dart.
      await orders.close();
    });
  });
}
