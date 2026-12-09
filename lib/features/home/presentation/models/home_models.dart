import 'package:flutter/painting.dart';

/// A product shown in the Home carousel or "New collections" list.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.image,
    this.imageFrame,
  });

  final String id;
  final String name;

  /// Price in USD.
  final double price;

  /// Transparent cut-out product photo.
  final String image;

  /// Art direction from Figma: where the photo sits, as fractions of the
  /// image box (left, top, width, height). `null` = fill the default slot.
  final Rect? imageFrame;

  String get formattedPrice => '\$${price.toStringAsFixed(2)}';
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
