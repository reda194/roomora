import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../home/presentation/models/home_models.dart';

/// One line in the cart.
class CartItem extends Equatable {
  const CartItem({required this.product, this.quantity = 1});

  static const int minQuantity = 1;
  static const int maxQuantity = 99;

  final Product product;
  final int quantity;

  double get lineTotal => product.price * quantity;

  CartItem copyWith({int? quantity}) => CartItem(
    product: product,
    quantity: (quantity ?? this.quantity).clamp(minQuantity, maxQuantity),
  );

  @override
  List<Object?> get props => [product.id, quantity];
}

/// App-scoped cart (most recently added first). In-memory for now.
class CartCubit extends Cubit<List<CartItem>> {
  CartCubit([List<CartItem> initial = const []])
    : super(List.unmodifiable(initial));

  /// Seeds one of each product (used for the Figma placeholder cart).
  CartCubit.withProducts(List<Product> products)
    : this([for (final p in products) CartItem(product: p)]);

  int get itemCount => state.fold(0, (sum, i) => sum + i.quantity);
  double get subtotal => state.fold(0, (sum, i) => sum + i.lineTotal);

  CartItem? itemFor(String productId) {
    for (final i in state) {
      if (i.product.id == productId) return i;
    }
    return null;
  }

  /// Adds [product]; if it's already in the cart, bumps its quantity.
  void add(Product product, {int quantity = 1}) {
    final existing = itemFor(product.id);
    if (existing != null) {
      setQuantity(product.id, existing.quantity + quantity);
    } else {
      emit(
        List.unmodifiable([
          CartItem(product: product).copyWith(quantity: quantity),
          ...state,
        ]),
      );
    }
  }

  void setQuantity(String productId, int quantity) => emit(
    List.unmodifiable([
      for (final i in state)
        i.product.id == productId ? i.copyWith(quantity: quantity) : i,
    ]),
  );

  void remove(String productId) =>
      emit(List.unmodifiable(state.where((i) => i.product.id != productId)));

  void clear() => emit(const []);

  /// Replaces the cart (e.g. with the server copy after sign-in).
  void replaceAll(List<CartItem> items) => emit(List.unmodifiable(items));
}
