import 'package:flutter_bloc/flutter_bloc.dart';

/// Recent search terms, most recent first. App-scoped so history survives
/// leaving the Search screen. In-memory for now (no persistence layer yet).
class SearchHistoryCubit extends Cubit<List<String>> {
  SearchHistoryCubit([List<String> initial = seed])
    : super(List.unmodifiable(initial));

  /// Max terms kept.
  static const int capacity = 20;

  /// Placeholder history: the three Figma rows first, padded to the
  /// "(10)" total Figma shows in "View all search history".
  static const List<String> seed = [
    'Superstar Shoes',
    'Reusable Tote Bag (Medium)',
    'Adibreak Pants',
    'Elegant Armchair',
    'B2 lounge chair',
    'Solace Chair',
    'Duplo high chair',
    'Oak dining table',
    'Bar stool',
    'Study desk',
  ];

  /// Moves [term] to the top (deduplicated, case-insensitive).
  void add(String term) {
    final t = term.trim();
    if (t.isEmpty) return;
    final rest = state.where((e) => e.toLowerCase() != t.toLowerCase());
    emit(List.unmodifiable([t, ...rest].take(capacity)));
  }

  void remove(String term) =>
      emit(List.unmodifiable(state.where((e) => e != term)));

  void clear() => emit(const []);
}
