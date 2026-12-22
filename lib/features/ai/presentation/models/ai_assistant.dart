import 'package:equatable/equatable.dart';

import '../../../home/presentation/models/home_catalog.dart';
import '../../../home/presentation/models/home_models.dart';

/// One answer from AI Roomora: a headline and the products it found.
class AiAnswer extends Equatable {
  const AiAnswer({
    required this.headline,
    required this.products,
    this.photoPath,
  });

  final String headline;
  final List<Product> products;

  /// The scanned photo this answers, if any (shown above the headline).
  final String? photoPath;

  bool get isEmpty => products.isEmpty;

  @override
  List<Object?> get props => [headline, products, photoPath];
}

/// The three Figma quick actions (AI Roomora Add Prompt, 1:11167).
enum AiQuickAction {
  findProducts(
    '🛍️ Find Products You’ll Love',
    'Browse personalized product suggestions based on your preferences.',
  ),
  dealsOnFavorites(
    '🎯 Get Deals on Your Favorites',
    "Show me discounts on items you've been eyeing.",
  ),
  trending(
    '🔖 Browse Trending Items',
    // Figma: "…in fashion right now" (copy slip — this is a furniture app).
    'See what’s hot and happening in home decor right now.',
  );

  const AiQuickAction(this.title, this.description);

  final String title;
  final String description;
}

/// AI Roomora's product search. A local, rule-based stand-in so the whole
/// flow works offline; swap [search] for the AI backend call.
// TODO: replace with the AI search API (text, voice transcript, image).
class AiAssistant {
  const AiAssistant({this.catalog = const []});

  /// Products the assistant can recommend; defaults to the Figma picks.
  final List<Product> catalog;

  List<Product> get _products =>
      catalog.isEmpty ? HomeCatalog.favoritesSeed : catalog;

  /// "Under $150" counts as budget-friendly.
  static const double budgetMax = 150;

  /// Answers a free-text prompt, optionally about an attached product
  /// ("find me something like this").
  AiAnswer search(String prompt, {Product? attachment}) {
    final q = prompt.trim().toLowerCase();
    if (attachment != null && q.isEmpty) return _similarTo(attachment);

    var results = _products.toList();
    final budget = _hasAny(q, const ['budget', 'cheap', 'affordable', 'deal']);
    if (budget) {
      results = results.where((p) => p.price <= budgetMax).toList()
        ..sort((a, b) => a.price.compareTo(b.price));
    }
    final seating = _hasAny(q, const [
      'sofa',
      'chair',
      'seat',
      'lounge',
      'armchair',
      'couch',
    ]);
    if (!seating && !budget && q.isNotEmpty) {
      // Otherwise match words against product names.
      final words = q.split(RegExp(r'\W+')).where((w) => w.length > 2);
      results = results
          .where((p) => words.any((w) => p.name.toLowerCase().contains(w)))
          .toList();
    }
    if (attachment != null) {
      results = [
        for (final p in _similarTo(attachment).products)
          if (results.contains(p)) p,
      ];
    }
    if (results.isEmpty) {
      return AiAnswer(
        headline:
            'I couldn’t find anything for “${prompt.trim()}”. '
            'Try describing it another way.',
        products: const [],
      );
    }
    final headline = q.contains('sofa')
        // Figma's answer to "Stylish Sofas by Roomora".
        ? 'Here are Elegant Sofas from Roomora for Modern Living'
        : budget
        ? 'Here are budget-friendly picks under \$${budgetMax.round()}'
        : 'Here’s what I found for “${prompt.trim()}”';
    return AiAnswer(headline: headline, products: results);
  }

  /// Answers a scanned photo ("find furniture like this").
  // TODO: send the photo to the visual-search API; this returns the
  // catalog's seating as a stand-in.
  AiAnswer searchPhoto(String photoPath) => AiAnswer(
    headline: 'Here are pieces that match your photo',
    products: _products,
    photoPath: photoPath,
  );

  /// Answers a quick action. [favorites] personalises the results.
  AiAnswer quickAction(
    AiQuickAction action, {
    List<Product> favorites = const [],
  }) {
    switch (action) {
      case AiQuickAction.findProducts:
        final liked = {for (final p in favorites) p.id};
        // Unseen products first, then the ones already liked.
        final ranked = [
          ..._products.where((p) => !liked.contains(p.id)),
          ..._products.where((p) => liked.contains(p.id)),
        ];
        return AiAnswer(
          headline: 'Here are products picked for you',
          products: ranked,
        );
      case AiQuickAction.dealsOnFavorites:
        final source = favorites.isEmpty ? _products : favorites;
        return AiAnswer(
          headline: 'Here are the best prices on your favorites',
          products: source.toList()..sort((a, b) => a.price.compareTo(b.price)),
        );
      case AiQuickAction.trending:
        return AiAnswer(
          headline: 'Here’s what’s trending at Roomora',
          products: _products.toList()
            ..sort(
              (a, b) => (b.reviewCount ?? 0).compareTo(a.reviewCount ?? 0),
            ),
        );
    }
  }

  AiAnswer _similarTo(Product p) {
    final others = _products.where((o) => o.id != p.id).toList()
      ..sort(
        (a, b) =>
            (a.price - p.price).abs().compareTo((b.price - p.price).abs()),
      );
    return AiAnswer(
      headline: 'Here are pieces like the ${p.name}',
      products: others,
    );
  }

  static bool _hasAny(String q, List<String> words) => words.any(q.contains);
}
