import 'package:flutter/painting.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/utils/currency.dart';

/// A product shown in the Home carousel, "New collections" list and Details.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.image,
    this.imageFrame,
    this.detailImageFrame,
    this.gridImage,
    this.category = CategoryKind.armchair,
    this.description,
    this.rating = 4.8,
    this.reviewCount = 251,
    this.seller = Seller.placeholder,
    this.currency = 'USD',
  }) : stockQuantity = null,
       slug = null,
       categoryId = null,
       isFeatured = false,
       isLive = false;

  /// A catalog product from the backend. Reviews and sellers are not part
  /// of the backend model, so they are absent rather than placeholders.
  const Product.live({
    required this.id,
    required this.name,
    required this.price,
    required this.image,
    required this.currency,
    required int this.stockQuantity,
    required String this.slug,
    this.gridImage,
    this.category = CategoryKind.armchair,
    this.categoryId,
    this.description,
    this.isFeatured = false,
  }) : imageFrame = null,
       detailImageFrame = null,
       rating = null,
       reviewCount = null,
       seller = null,
       isLive = true;

  final String id;
  final String name;

  /// Price in [currency].
  final double price;

  /// ISO 4217 code; demo fixtures are USD, the live catalog is SAR.
  final String currency;

  /// Units in stock from the backend; `null` for demo fixtures (unlimited).
  /// Checkout must still re-check stock on the server.
  final int? stockQuantity;

  bool get isInStock => stockQuantity == null || stockQuantity! > 0;

  /// Backend slug. Equal to the old Flutter demo id, so locally saved
  /// carts/favorites can be matched to server products.
  final String? slug;

  /// Backend category UUID (live products only).
  final String? categoryId;

  /// From the backend catalog (vs. a Figma demo fixture).
  final bool isLive;

  /// Marked featured in the backend catalog (Home carousel).
  final bool isFeatured;

  /// Transparent cut-out product photo: an asset path, or an https URL for
  /// live products.
  final String image;

  /// Art direction from Figma: where the photo sits in its list/card slot,
  /// as fractions of the image box (left, top, width, height).
  /// `null` = fill the default slot.
  final Rect? imageFrame;

  /// Same, for the 380x324 Details image card. `null` = contain, centered.
  final Rect? detailImageFrame;

  /// Figma's ready-made 2-column grid tile (photo on the squircle tile),
  /// used by Favorites and AI results. `null` = composed from [image].
  final String? gridImage;

  /// Home category chip this product belongs to. Every catalog item so far
  /// is seating ("Armchairs").
  final CategoryKind category;

  /// Long description; falls back to the Figma copy with this name.
  final String? description;

  /// Demo-only review data; `null` for live products (no reviews backend).
  final double? rating;
  final int? reviewCount;

  /// Demo-only seller; `null` for live products (no sellers backend).
  final Seller? seller;

  String get formattedPrice => formatMoney(price, currency);

  /// Live products show only real copy (empty when the catalog has none);
  /// demo fixtures fall back to the Figma text with the name substituted.
  String get displayDescription {
    if (description case final d?) return d;
    if (isLive) return '';
    return 'Elevate your home with the $name – built for style, comfort, and '
        'durability. With plush cushions, UV-resistant fabric, and an '
        'adjustable reclining back, it’s perfect for indoor or outdoor '
        'lounging, offering lasting support and timeless elegance.';
  }
}

/// Shop/designer shown on the product Details screen.
class Seller {
  const Seller({
    required this.name,
    required this.avatar,
    required this.followers,
    this.isVerified = false,
  });

  final String name;
  final String avatar;

  /// Display string, e.g. "2.3k".
  final String followers;
  final bool isVerified;

  /// Figma placeholder seller.
  static const placeholder = Seller(
    name: 'Jane Cooper',
    avatar: AppAssets.sellerAvatar,
    followers: '2.3k',
    isVerified: true,
  );
}

/// Kinds of chips in the Home category row.
enum CategoryKind { ai, all, armchair, stool, table, desk }

class Category {
  const Category({required this.kind, required this.label, this.icon});

  final CategoryKind kind;

  /// Accessible name (also shown as text when [icon] is null, e.g. "All").
  final String label;

  /// 32x32 SVG icon; `null` renders [label] as text.
  final String? icon;

  /// The AI chip opens the assistant instead of filtering.
  bool get isAction => kind == CategoryKind.ai;
}
