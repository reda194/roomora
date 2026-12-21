import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../home/presentation/models/home_models.dart';

/// App-scoped wishlist, most recently liked first. In-memory until the
/// account API exists.
class FavoritesCubit extends Cubit<List<Product>> {
  FavoritesCubit([List<Product> initial = const []])
    : super(List.unmodifiable(initial));

  bool contains(String productId) => state.any((p) => p.id == productId);

  void clear() => emit(const []);

  /// Replaces the list (e.g. with the server copy after sign-in).
  void replaceAll(List<Product> products) => emit(List.unmodifiable(products));

  /// Likes [product], or un-likes it if already liked.
  void toggle(Product product) => emit(
    List.unmodifiable(
      contains(product.id)
          ? state.where((p) => p.id != product.id)
          : [product, ...state],
    ),
  );
}
