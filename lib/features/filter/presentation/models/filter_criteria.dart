import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show RangeValues;

/// Product filter chosen in the Filter sheet.
class FilterCriteria extends Equatable {
  const FilterCriteria({this.price = defaultPrice, this.categories = const {}});

  /// Slider domain in USD. With the slider's thumb inset this places
  /// $100 / $500 within 1.5px of their Figma positions (x 89 / 294 of 380).
  static const double minPrice = 0;
  static const double maxPrice = 600;
  static const double priceStep = 10;

  /// Figma default selection.
  static const RangeValues defaultPrice = RangeValues(100, 500);

  /// Category tags. Figma (Filter, 1:8478) shows template tags
  /// (Electronics, Cloths, Sound, Appliance, Other) that don't fit a
  /// furniture store, so these are the Home category chips instead.
  static const List<String> availableCategories = [
    'Armchairs',
    'Stools',
    'Tables',
    'Desks',
  ];

  final RangeValues price;
  final Set<String> categories;

  /// "Clear All": full price range, no categories.
  static const FilterCriteria cleared = FilterCriteria(
    price: RangeValues(minPrice, maxPrice),
  );

  FilterCriteria copyWith({RangeValues? price, Set<String>? categories}) =>
      FilterCriteria(
        price: price ?? this.price,
        categories: categories ?? this.categories,
      );

  FilterCriteria toggleCategory(String category) {
    final next = {...categories};
    next.contains(category) ? next.remove(category) : next.add(category);
    return copyWith(categories: next);
  }

  @override
  List<Object?> get props => [price.start, price.end, categories];
}
