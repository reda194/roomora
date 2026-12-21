import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/backend/api_client.dart';
import '../../../core/backend/live_backend.dart';
import '../../../core/backend/live_sync.dart';
import '../../cart/presentation/cubit/cart_cubit.dart';
import '../../checkout/presentation/models/checkout_order.dart';
import 'cubit/orders_cubit.dart';

/// Payment label for live orders: the backend takes cash on delivery only.
const String cashOnDeliveryLabel = 'Cash on delivery';

/// Demo builds keep the local flow (saved cards, the card form, a simulated
/// gateway). Live builds place real cash-on-delivery orders on the server
/// ([placeLiveOrder]) and never simulate a card payment: no payment
/// provider is integrated.
bool isDemoCheckout(BuildContext context) =>
    LiveBackend.maybeOf(context) == null;

/// Tells the user, truthfully, that cards cannot be charged in this build.
Future<void> showCardPaymentUnavailable(BuildContext context) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Card payments aren’t available yet'),
        content: const Text(
          'Nothing has been charged. Orders are paid in cash on delivery: '
          'go back to Checkout to place yours.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );

/// Records a paid demo order and, when it came from the Cart, takes the
/// bought items out of the cart. The single entry point for both demo
/// payment paths (saved method on Checkout, new card on Payment Method).
PlacedOrder placeOrder(
  BuildContext context,
  CheckoutOrder order, {
  required String paidWith,
}) {
  if (!isDemoCheckout(context)) {
    // Defense in depth: live orders go through [placeLiveOrder] only.
    throw StateError('Demo ordering is not available in live builds');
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

/// Places [order] on the server as cash on delivery and records it.
///
/// Reuse [idempotencyKey] for every retry of the same order: if an earlier
/// attempt reached the server, the same order comes back instead of a
/// duplicate. Throws [ApiException]; see [checkoutErrorMessage].
Future<PlacedOrder> placeLiveOrder(
  BuildContext context,
  CheckoutOrder order, {
  required String idempotencyKey,
}) async {
  final live = LiveBackend.maybeOf(context);
  if (live == null) {
    throw StateError('Live ordering needs a configured backend');
  }
  final sync = context.read<LiveSync?>();
  final orders = context.read<OrdersCubit>();
  final cart = context.read<CartCubit>();

  final placed = await live.userData.placeOrder(
    order,
    idempotencyKey: idempotencyKey,
  );
  if (sync != null) {
    // Adds the order and reloads the cart the server already updated.
    await sync.orderPlaced(placed);
  } else {
    orders.addServerOrder(placed);
    if (order.fromCart) {
      for (final line in order.lines) {
        cart.remove(line.product.id);
      }
    }
  }
  return placed;
}

/// Whether a failed checkout may still have reached the server, so the user
/// should retry with the same order (and idempotency key).
bool isUncertainCheckoutFailure(ApiException e) =>
    e.code == 'NETWORK_ERROR' ||
    e.code == 'TIMEOUT' ||
    (e.statusCode ?? 0) >= 500;

/// A clear, user-safe message for a failed live checkout.
String checkoutErrorMessage(ApiException e, CheckoutOrder order) {
  final details = e.details;
  final productId = details is Map ? details['productId'] : null;
  String? productName;
  for (final line in order.lines) {
    if (line.product.id == productId) productName = line.product.name;
  }
  final name = productName ?? 'A product';

  switch (e.code) {
    case 'OUT_OF_STOCK':
      final available = details is Map ? details['available'] : null;
      if (available is int && available > 0) {
        return 'Only $available left of $name. Lower the quantity and try '
            'again.';
      }
      return '$name is out of stock. Remove it to place your order.';
    case 'PRODUCT_UNAVAILABLE':
      return '$name is no longer available. Remove it to place your order.';
    case 'ADDRESS_NOT_FOUND':
      return 'Your delivery address was not found. Choose it again.';
    case 'VALIDATION_ERROR' || 'INVALID_ITEMS':
      return 'Something in this order isn’t valid. Review it and try again.';
  }
  if (isUncertainCheckoutFailure(e)) {
    return 'We couldn’t confirm your order. Tap Place Order again: it won’t '
        'be placed twice.';
  }
  return e.userMessage;
}
