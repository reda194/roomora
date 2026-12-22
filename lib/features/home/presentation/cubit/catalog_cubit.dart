import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/backend/api_client.dart';
import '../../../../core/backend/catalog_repository.dart';
import '../models/home_catalog.dart';
import '../models/home_models.dart';

enum CatalogStatus { loading, ready, failed }

class CatalogState extends Equatable {
  const CatalogState({
    this.status = CatalogStatus.loading,
    this.categories = const [],
    this.all = const [],
    this.featured = const [],
    this.newCollections = const [],
    this.error,
  });

  final CatalogStatus status;
  final List<CatalogCategory> categories;

  /// Every published product (also used to resolve saved cart/favorite ids).
  final List<Product> all;
  final List<Product> featured;
  final List<Product> newCollections;

  /// User-facing reason the catalog failed to load.
  final String? error;

  /// Currency of the catalog (all products share one; USD for demo).
  String get currency => all.isEmpty ? 'USD' : all.first.currency;

  @override
  List<Object?> get props => [
    status,
    categories,
    all,
    featured,
    newCollections,
    error,
  ];
}

/// The product catalog: the backend's in live builds, the Figma fixtures
/// (`HomeCatalog`) in demo builds and tests. Prices, currency and stock are
/// shown exactly as the server returns them.
class CatalogCubit extends Cubit<CatalogState> {
  /// Demo catalog, ready immediately.
  CatalogCubit.demo()
    : _repo = null,
      super(
        CatalogState(
          status: CatalogStatus.ready,
          all: HomeCatalog.all,
          featured: HomeCatalog.featured,
          newCollections: HomeCatalog.newCollections,
        ),
      );

  /// Live catalog; call [load].
  CatalogCubit.live(CatalogRepository repo)
    : _repo = repo,
      super(const CatalogState());

  final CatalogRepository? _repo;

  bool get isLive => _repo != null;

  /// The app's catalog, or `null` when a screen is built without one
  /// (standalone previews/tests) — callers then use the demo fixtures.
  static CatalogCubit? maybeOf(BuildContext context) =>
      context.read<CatalogCubit?>();

  /// True only in live builds.
  static bool isLiveIn(BuildContext context) =>
      maybeOf(context)?.isLive ?? false;

  /// The Figma fixtures as a ready catalog.
  static final CatalogState demoState = CatalogState(
    status: CatalogStatus.ready,
    all: HomeCatalog.all,
    featured: HomeCatalog.featured,
    newCollections: HomeCatalog.newCollections,
  );

  Future<void> load() async {
    final repo = _repo;
    if (repo == null) return;
    emit(CatalogState(categories: state.categories, all: state.all));
    try {
      final categories = await repo.categories();
      final results = await Future.wait([
        repo.products(),
        repo.firstPage(sort: ProductSort.newest),
      ]);
      final all = results[0];
      if (isClosed) return;
      emit(
        CatalogState(
          status: CatalogStatus.ready,
          categories: categories,
          all: all,
          featured: [
            for (final p in all)
              if (p.isFeatured) p,
          ],
          newCollections: results[1],
        ),
      );
    } on ApiException catch (e) {
      if (!isClosed) _fail(e.userMessage);
    } on Exception {
      if (!isClosed) _fail('Could not load the store. Try again.');
    }
  }

  void _fail(String message) => emit(
    CatalogState(
      status: CatalogStatus.failed,
      categories: state.categories,
      all: state.all,
      error: message,
    ),
  );

  /// A loaded product by id, or by slug (ids saved by older demo builds).
  Product? byId(String id) {
    for (final p in state.all) {
      if (p.id == id || p.slug == id) return p;
    }
    return null;
  }

  // ── Server queries (live) / fixture lookups (demo) ──────────────────

  Future<List<Product>> inCategory(CategoryKind kind) async {
    final repo = _repo;
    if (repo == null) return HomeCatalog.inCategory(kind);
    final ids = _categoryIds({kind});
    if (ids.isEmpty) return const [];
    return repo.products(categoryId: ids.first);
  }

  Future<List<Product>> search(String query) async {
    final repo = _repo;
    if (repo == null) return HomeCatalog.search(query);
    return repo.products(query: query);
  }

  /// Price range plus any of the Filter sheet's category labels (any
  /// category when empty). The API filters one category per request, so
  /// several categories are fetched in parallel and merged.
  Future<List<Product>> filtered({
    required double min,
    required double max,
    Set<String> categories = const {},
  }) async {
    final repo = _repo;
    if (repo == null) {
      return HomeCatalog.filtered(min: min, max: max, categories: categories);
    }
    if (categories.isEmpty) {
      return repo.products(minPrice: min, maxPrice: max);
    }
    final kinds = {
      for (final c in HomeCatalog.categories)
        if (categories.contains(c.label)) c.kind,
    };
    final ids = _categoryIds(kinds);
    if (ids.isEmpty) return const [];
    final pages = await Future.wait([
      for (final id in ids)
        repo.products(categoryId: id, minPrice: min, maxPrice: max),
    ]);
    final seen = <String>{};
    return [
      for (final page in pages)
        for (final p in page)
          if (seen.add(p.id)) p,
    ];
  }

  List<String> _categoryIds(Set<CategoryKind> kinds) => [
    for (final c in state.categories)
      if (kinds.contains(c.kind)) c.id,
  ];
}
