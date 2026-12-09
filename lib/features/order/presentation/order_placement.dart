import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cart/presentation/cubit/cart_cubit.dart';
import '../../checkout/presentation/models/checkout_order.dart';
import 'cubit/orders_cubit.dart';

/// Records a paid order and, when it came from the Cart, takes the bought
/// items out of the cart. The single entry point for both payment paths
/// (saved method on Checkout, new card on Payment Method).
PlacedOrder placeOrder(
  BuildContext context,
  CheckoutOrder order, {
  required String paidWith,
}) {
  // TODO: charge via the payments API and place the order server-side.
  final placed = context.read<OrdersCubit>().place(order, paidWith: paidWith);
  if (order.fromCart) {
    final cart = context.read<CartCubit>();
    for (final line in order.lines) {
      cart.remove(line.product.id);
    }
  }
  return placed;
}
