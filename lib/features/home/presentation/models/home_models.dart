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
  });

  final String id;
  final String name;

  /// Price in USD.
  final double price;

  /// Transparent cut-out product photo.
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

  final double rating;
  final int reviewCount;
  final Seller seller;

  String get formattedPrice => formatUsd(price);

  /// Placeholder until the catalog API provides real copy (Figma text with
  /// the product name substituted).
  String get displayDescription =>
      description ??
      'Elevate your home with the $name – built for style, comfort, and '
          'durability. With plush cushions, UV-resistant fabric, and an '
          'adjustable reclining back, it’s perfect for indoor or outdoor '
          'lounging, offering lasting support and timeless elegance.';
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
