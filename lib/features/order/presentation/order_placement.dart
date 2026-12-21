import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/backend/live_backend.dart';
import '../../cart/presentation/cubit/cart_cubit.dart';
import '../../checkout/presentation/models/checkout_order.dart';
import 'cubit/orders_cubit.dart';

/// Live builds cannot place orders yet: the backend has no checkout
/// endpoint (server-side pricing, stock reservation and order creation),
/// and no payment method is integrated. Demo builds keep the local flow.
bool isOrderingAvailable(BuildContext context) =>
    LiveBackend.maybeOf(context) == null;

/// Tells the user, truthfully, that nothing was ordered or charged.
Future<void> showOrderingUnavailable(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('Ordering opens soon'),
    content: const Text(
      'Placing orders in the app isn’t available yet, so nothing has been '
      'ordered or charged. Your cart is saved for when it opens.',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('OK'),
      ),
    ],
  ),
);

/// Records a paid order and, when it came from the Cart, takes the bought
/// items out of the cart. The single entry point for both payment paths
/// (saved method on Checkout, new card on Payment Method). Demo only — see
/// [isOrderingAvailable].
PlacedOrder placeOrder(
  BuildContext context,
  CheckoutOrder order, {
  required String paidWith,
}) {
  if (!isOrderingAvailable(context)) {
    // Defense in depth: callers check first; never fake a live order.
    throw StateError('Ordering is not available in live builds');
  }
  final placed = context.read<OrdersCubit>().place(order, paidWith: paidWith);
  if (order.fromCart) {
    final cart = context.read<CartCubit>();
    for (final line in order.lines) {
      cart.remove(line.product.id);
    }
  }
  return placed;
}
