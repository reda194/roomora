import 'package:equatable/equatable.dart';

import '../../../home/presentation/models/home_models.dart';

/// A single-product order on the Checkout screen. Totals are derived, so
/// they always add up (Figma's sample numbers don't: $2752 for 1 x $172).
class CheckoutOrder extends Equatable {
  const CheckoutOrder({
    required this.product,
    this.quantity = 1,
    this.deliveryFee = defaultDeliveryFee,
  }) : assert(quantity >= minQuantity && quantity <= maxQuantity);

  static const int minQuantity = 1;
  static const int maxQuantity = 99;

  /// Figma "Delivery: $5.00".
  static const double defaultDeliveryFee = 5;

  final Product product;
  final int quantity;
  final double deliveryFee;

  double get subtotal => product.price * quantity;
  double get total => subtotal + deliveryFee;

  bool get canDecrease => quantity > minQuantity;
  bool get canIncrease => quantity < maxQuantity;

  CheckoutOrder withQuantity(int value) => CheckoutOrder(
    product: product,
    quantity: value.clamp(minQuantity, maxQuantity),
    deliveryFee: deliveryFee,
  );

  @override
  List<Object?> get props => [product.id, quantity, deliveryFee];
}
