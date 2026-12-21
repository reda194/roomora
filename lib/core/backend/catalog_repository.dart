import '../../features/home/presentation/models/home_models.dart';
import 'api_client.dart';

/// A backend category (`GET /v1/categories`).
class CatalogCategory {
  const CatalogCategory({
    required this.id,
    required this.slug,
    required this.name,
    this.kind,
  });

  final String id;
  final String slug;
  final String name;

  /// The Home chip it belongs to, when the app has one for it.
  final CategoryKind? kind;
}

/// Server-side product sort (`GET /v1/products?sort=`).
enum ProductSort {
  featured('featured'),
  newest('newest'),
  priceAsc('price_asc'),
  priceDesc('price_desc');

  const ProductSort(this.value);
  final String value;
}

/// Catalog reads from the Roomora API. Prices, currency and stock come from
/// the server as-is; nothing is computed on the device.
class CatalogRepository {
  CatalogRepository(this._api);

  final ApiClient _api;

  /// Backend slug → Home chip. Chips without a backend category stay empty.
  static const Map<String, CategoryKind> kindBySlug = {
    'armchairs': CategoryKind.armchair,
    'stools': CategoryKind.stool,
    'tables': CategoryKind.table,
    'desks': CategoryKind.desk,
  };

  static const int maxPageSize = 100;

  Map<String, CatalogCategory> _categoriesById = const {};

  Future<List<CatalogCategory>> categories() async {
    final categories = [
      for (final json in await _allPages('categories', const {}))
        CatalogCategory(
          id: json['id'] as String,
          slug: json['slug'] as String,
          name: json['name'] as String,
          kind: kindBySlug[json['slug']],
        ),
    ];
    _categoriesById = {for (final c in categories) c.id: c};
    return categories;
  }

  /// Longest search text the API accepts (`q`, 400 above it).
  static const int maxQueryLength = 100;

  /// Every published product matching the filters (all pages).
  ///
  /// Inputs are kept within the API's rules instead of failing with a 400:
  /// the search text is cut to [maxQueryLength] and a reversed price range
  /// is swapped (the API rejects `minPrice > maxPrice`).
  Future<List<Product>> products({
    String? query,
    String? categoryId,
    double? minPrice,
    double? maxPrice,
    ProductSort sort = ProductSort.featured,
  }) async {
    final q = query?.trim();
    final (
      low,
      high,
    ) = minPrice != null && maxPrice != null && minPrice > maxPrice
        ? (maxPrice, minPrice)
        : (minPrice, maxPrice);
    return [
      for (final json in await _allPages('products', {
        'q': q != null && q.length > maxQueryLength
            ? q.substring(0, maxQueryLength)
            : q,
        'categoryId': categoryId,
        'minPrice': low,
        'maxPrice': high,
        'sort': sort.value,
      }))
        parseProduct(json),
    ];
  }

  /// One page, for capped lists (e.g. "New collections").
  Future<List<Product>> firstPage({
    ProductSort sort = ProductSort.featured,
    int pageSize = 10,
  }) async {
    final body = await _api.get(
      'products',
      query: {'sort': sort.value, 'page': 1, 'pageSize': pageSize},
    );
    return [
      for (final json in body['data'] as List)
        parseProduct(json as Map<String, dynamic>),
    ];
  }

  Future<Product> product(String id) async =>
      parseProduct(await _api.get('products/$id'));

  Future<List<Map<String, dynamic>>> _allPages(
    String path,
    Map<String, Object?> query,
  ) async {
    final rows = <Map<String, dynamic>>[];
    for (var page = 1; ; page++) {
      final body = await _api.get(
        path,
        query: {...query, 'page': page, 'pageSize': maxPageSize},
      );
      rows.addAll((body['data'] as List).cast<Map<String, dynamic>>());
      final totalPages = (body['pagination'] as Map)['totalPages'] as int;
      if (page >= totalPages) return rows;
    }
  }

  /// Maps a backend product. Image `displayOrder` 0 is the cut-out photo,
  /// 1 the ready-made grid tile (see backend `supabase/seed.sql`).
  Product parseProduct(Map<String, dynamic> json) {
    final images = [
      for (final i in (json['images'] as List? ?? const []))
        i as Map<String, dynamic>,
    ]..sort((a, b) => (a['displayOrder'] as int).compareTo(b['displayOrder']));
    String? urlAt(int order) {
      for (final i in images) {
        if (i['displayOrder'] == order) return i['url'] as String?;
      }
      return null;
    }

    final categoryId = json['categoryId'] as String?;
    return Product.live(
      id: json['id'] as String,
      slug: json['slug'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      currency: json['currency'] as String,
      stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 0,
      image:
          urlAt(0) ?? (images.isNotEmpty ? images.first['url'] as String : ''),
      gridImage: urlAt(1),
      categoryId: categoryId,
      category: _categoriesById[categoryId]?.kind ?? CategoryKind.armchair,
      description: json['description'] as String?,
      isFeatured: json['isFeatured'] as bool? ?? false,
    );
  }
}
