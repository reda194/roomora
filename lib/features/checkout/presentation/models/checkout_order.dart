import 'package:equatable/equatable.dart';

import '../../../address/presentation/models/shipping_address.dart';
import '../../../home/presentation/models/home_models.dart';
import 'voucher.dart';

/// Delivery pricing shared by Cart and Checkout, so both show the same
/// numbers. Reconciles Figma's two samples: the Cart (6 items, ~$927)
/// shows "Shipping: FREE", the Checkout (1 × $172) shows "Delivery: $5".
abstract final class DeliveryPolicy {
  // TODO: confirm the free-delivery threshold with the business.
  static const double freeFrom = 500;
  static const double standardFee = 5;

  static double feeFor(double subtotal) =>
      subtotal >= freeFrom ? 0 : standardFee;
}

/// One product line of an order.
class OrderLine extends Equatable {
  const OrderLine({required this.product, this.quantity = 1})
    : assert(quantity >= minQuantity && quantity <= maxQuantity);

  static const int minQuantity = 1;
  static const int maxQuantity = 99;

  final Product product;
  final int quantity;

  double get lineTotal => product.price * quantity;

  bool get canDecrease => quantity > minQuantity;
  bool get canIncrease => quantity < maxQuantity;

  OrderLine withQuantity(int value) => OrderLine(
    product: product,
    quantity: value.clamp(minQuantity, maxQuantity),
  );

  @override
  List<Object?> get props => [product.id, quantity];
}

/// An order being checked out: one product ("Buy now") or the whole cart.
/// Totals are derived, so they always add up (Figma's sample numbers
/// don't: $2752 for 1 x $172).
class CheckoutOrder extends Equatable {
  const CheckoutOrder({
    required this.lines,
    this.address = defaultAddress,
    this.voucher,
    this.fromCart = false,
    this.note = '',
  });

  /// The customer's note for the store/courier (live orders: sent as
  /// `customerNote`, at most [maxNoteLength] characters).
  final String note;

  static const int maxNoteLength = 500;

  /// A single product, e.g. from Product details.
  CheckoutOrder.single(Product product, {int quantity = 1})
    : this(
        lines: [OrderLine(product: product, quantity: quantity)],
      );

  static const ShippingAddress defaultAddress = ShippingAddress.home;

  final List<OrderLine> lines;
  final ShippingAddress address;
  final Voucher? voucher;

  /// Bought from the Cart: the purchased lines leave the cart once paid.
  final bool fromCart;

  int get itemCount => lines.fold(0, (sum, l) => sum + l.quantity);

  /// Currency of the lines (one catalog currency; USD for demo fixtures).
  String get currency => lines.isEmpty ? 'USD' : lines.first.product.currency;

  /// Contains live catalog products: delivery, vouchers and the total are
  /// decided by the server, so they are not computed on the device.
  bool get isLive => lines.any((l) => l.product.isLive);
  double get subtotal => lines.fold(0, (sum, l) => sum + l.lineTotal);
  double get deliveryFee => DeliveryPolicy.feeFor(subtotal);

  /// What the applied voucher takes off (0 if none / not eligible).
  double get discount =>
      voucher?.discountFor(subtotal: subtotal, delivery: deliveryFee) ?? 0;

  double get total => subtotal + deliveryFee - discount;

  /// The first product (cards / titles that show one item).
  Product get leadProduct => lines.first.product;

  CheckoutOrder _copy({
    List<OrderLine>? lines,
    ShippingAddress? address,
    Voucher? Function()? voucher,
    String? note,
  }) => CheckoutOrder(
    lines: lines ?? this.lines,
    address: address ?? this.address,
    voucher: voucher != null ? voucher() : this.voucher,
    fromCart: fromCart,
    note: note ?? this.note,
  );

  CheckoutOrder withNote(String value) => _copy(note: value);

  CheckoutOrder withLineQuantity(String productId, int quantity) => _copy(
    lines: [
      for (final l in lines)
        l.product.id == productId ? l.withQuantity(quantity) : l,
    ],
  );

  CheckoutOrder withAddress(ShippingAddress value) => _copy(address: value);

  /// `null` removes the voucher.
  CheckoutOrder withVoucher(Voucher? value) => _copy(voucher: () => value);

  @override
  List<Object?> get props => [lines, address, voucher, fromCart, note];
}
