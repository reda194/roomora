import 'package:flutter/painting.dart';

import '../../../../core/constants/app_assets.dart';
import 'home_models.dart';

/// Placeholder Home content copied from Figma (Home, node 1:7575).
/// Replace with repository/API data once the catalog backend exists.
abstract final class HomeCatalog {
  static const List<Category> categories = [
    Category(
      kind: CategoryKind.ai,
      label: 'AI assistant',
      icon: AppAssets.categoryAi,
    ),
    Category(kind: CategoryKind.all, label: 'All'),
    Category(
      kind: CategoryKind.armchair,
      label: 'Armchairs',
      icon: AppAssets.categoryArmchair,
    ),
    Category(
      kind: CategoryKind.stool,
      label: 'Stools',
      icon: AppAssets.categoryStool,
    ),
    Category(
      kind: CategoryKind.table,
      label: 'Tables',
      icon: AppAssets.categoryTable,
    ),
    Category(
      kind: CategoryKind.desk,
      label: 'Desks',
      icon: AppAssets.categoryDesk,
    ),
  ];

  /// Carousel order left → right; Figma centers index 1.
  static const List<Product> featured = [
    Product(
      id: 'solace-chair',
      name: 'Solace Chair',
      price: 340,
      image: AppAssets.productSolaceChair,
    ),
    Product(
      id: 'elegant-armchair',
      name: 'Elegant Armchair',
      price: 340,
      image: AppAssets.productElegantArmchair,
      // 232x232 at (23, 7) inside the 270x319 card.
      imageFrame: Rect.fromLTWH(23 / 270, 7 / 319, 232 / 270, 232 / 319),
    ),
    Product(
      id: 'b2-lounge-chair',
      name: 'B2 lounge chair',
      price: 340,
      image: AppAssets.productB2LoungeChair,
    ),
  ];

  static const int initialFeaturedIndex = 1;

  static const List<Product> newCollections = [
    Product(
      id: 'duplo-high-chair',
      gridImage: AppAssets.gridDuploHighChair,
      name: 'Duplo high chair',
      price: 172,
      image: AppAssets.collectionDuploHighChair,
      // Figma: h 106.06%, left -12.38%, top 0, w 121.25%.
      imageFrame: Rect.fromLTWH(-0.1238, 0, 1.2125, 1.0606),
      // Details (1:8685) uses the same art direction in its 380x324 card.
      detailImageFrame: Rect.fromLTWH(-0.1238, 0, 1.2125, 1.0606),
    ),
    Product(
      id: 'b2-lounge-chair-collection',
      gridImage: AppAssets.gridB2LoungeChair,
      name: 'B2 lounge chair',
      price: 120,
      image: AppAssets.collectionB2LoungeChair,
      // Figma: h 86.87%, left -6.71%, top 5.05%, w 112.12%.
      imageFrame: Rect.fromLTWH(-0.0671, 0.0505, 1.1212, 0.8687),
    ),
  ];

  /// Cart contents shown in Figma (Cart, 1:7938), top to bottom. Image
  /// frames are the Figma crops inside the 115x99 tile.
  static final List<Product> cartSeed = [
    newCollections[0], // Duplo high chair, $172
    newCollections[1], // B2 lounge chair, $120
    const Product(
      id: 'd4-lounge-arm-wood',
      gridImage: AppAssets.gridD4LoungeArmWood,
      name: 'D4 lounge arm wood',
      price: 115,
      image: AppAssets.productD4LoungeArmWood,
      imageFrame: Rect.fromLTWH(-0.1739, -0.6481, 1.2348, 1.9125),
    ),
    const Product(
      id: 'ox-eyes-chair',
      gridImage: AppAssets.gridOxEyesChair,
      name: 'Ox eyes chair',
      price: 160,
      image: AppAssets.productOxEyesChair,
      imageFrame: Rect.fromLTWH(-0.2502, -0.1422, 1.4849, 1.1523),
    ),
    const Product(
      id: 'ox-duplo-high',
      gridImage: AppAssets.gridOxDuploHigh,
      name: 'Ox duplo high',
      price: 175,
      image: AppAssets.productOxDuploHigh,
      imageFrame: Rect.fromLTWH(0.1056, 0.1341, 0.7889, 0.7548),
    ),
    // A different photo/price from the Home carousel's "Solace Chair".
    const Product(
      id: 'solace-chair-classic',
      gridImage: AppAssets.gridSolaceChairClassic,
      name: 'Solace Chair',
      price: 185,
      image: AppAssets.productSolaceChairClassic,
      imageFrame: Rect.fromLTWH(-0.0261, -0.1061, 1.0609, 1.2323),
    ),
  ];

  /// Favorites shown in Figma (1:9406), top-left to bottom-right.
  static final List<Product> favoritesSeed = [
    cartSeed[0], // Duplo high chair
    cartSeed[1], // B2 lounge chair
    cartSeed[3], // Ox eyes chair
    cartSeed[4], // Ox duplo high
    cartSeed[2], // D4 lounge arm wood
    cartSeed[5], // Solace Chair
  ];

  /// Every product once (by id), Home order first — what browsing and
  /// search run over until the catalog API exists.
  // TODO: page through the catalog API instead.
  static List<Product> get all {
    final seen = <String>{};
    return [
      for (final p in [...featured, ...newCollections, ...cartSeed])
        if (seen.add(p.id)) p,
    ];
  }

  /// Name search, case-insensitive; every word must match.
  static List<Product> search(String query) {
    final words = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return const [];
    return [
      for (final p in all)
        if (words.every(p.name.toLowerCase().contains)) p,
    ];
  }

  static List<Product> inCategory(CategoryKind kind) => [
    for (final p in all)
      if (p.category == kind) p,
  ];

  static List<Product> priced(double min, double max) => [
    for (final p in all)
      if (p.price >= min && p.price <= max) p,
  ];

  /// Products in [min]..[max] whose category label is in [categories]
  /// (any category when empty) — the Filter sheet's criteria.
  static List<Product> filtered({
    required double min,
    required double max,
    Set<String> categories = const {},
  }) {
    final kinds = {
      for (final c in HomeCatalog.categories)
        if (categories.contains(c.label)) c.kind,
    };
    return [
      for (final p in priced(min, max))
        if (kinds.isEmpty || kinds.contains(p.category)) p,
    ];
  }

  /// Looks a product up by id (e.g. restoring a saved cart); `null` if it
  /// is no longer in the catalog.
  static Product? byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }
}
