import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../checkout/presentation/models/checkout_order.dart';

/// Where a placed order is in its lifecycle (Order history tabs).
enum OrderStatus { inProgress, completed }

/// Delivery stages shown on Track Order (Figma 1:10538).
/// [cancelled] is final and only possible from [atShop].
enum OrderStage { atShop, onTheWay, delivered, cancelled }

/// An order the user has placed.
class PlacedOrder extends Equatable {
  const PlacedOrder({
    required this.id,
    required this.order,
    required this.placedAt,
    this.paidWith = '',
    this.deliveredAt,
    this.cancelledAt,
  });

  /// Figma's timeline (02:50 → 03:20 → 03:45): the courier leaves the shop
  /// 30 min after the order is placed and delivers 25 min later.
  // TODO: replace with live status from the orders API.
  static const Duration pickupAfter = Duration(minutes: 30);
  static const Duration deliveryAfter = Duration(minutes: 55);

  final String id;
  final CheckoutOrder order;
  final DateTime placedAt;

  /// How it was paid, e.g. "Mastercard 5284 8922 7424 ****".
  final String paidWith;

  /// Set when delivery was confirmed early (e.g. by the API / courier).
  final DateTime? deliveredAt;

  /// Set when the user cancelled the order.
  final DateTime? cancelledAt;

  bool get isCancelled => cancelledAt != null;

  DateTime get pickupAt => placedAt.add(pickupAfter);

  /// When it was (or is expected to be) delivered.
  DateTime get arrivalAt => deliveredAt ?? placedAt.add(deliveryAfter);

  OrderStage stageAt(DateTime now) {
    if (cancelledAt != null) return OrderStage.cancelled;
    if (deliveredAt != null || !now.isBefore(arrivalAt)) {
      return OrderStage.delivered;
    }
    return now.isBefore(pickupAt) ? OrderStage.atShop : OrderStage.onTheWay;
  }

  /// Delivered and cancelled orders are both finished ("Order completed").
  OrderStatus statusAt(DateTime now) => switch (stageAt(now)) {
    OrderStage.delivered || OrderStage.cancelled => OrderStatus.completed,
    _ => OrderStatus.inProgress,
  };

  /// Orders can be cancelled until the courier picks them up.
  bool canCancelAt(DateTime now) => stageAt(now) == OrderStage.atShop;

  PlacedOrder _delivered(DateTime at) => PlacedOrder(
    id: id,
    order: order,
    placedAt: placedAt,
    paidWith: paidWith,
    deliveredAt: at,
  );

  PlacedOrder _cancelled(DateTime at) => PlacedOrder(
    id: id,
    order: order,
    placedAt: placedAt,
    paidWith: paidWith,
    cancelledAt: at,
  );

  @override
  List<Object?> get props => [
    id,
    order,
    placedAt,
    paidWith,
    deliveredAt,
    cancelledAt,
  ];
}

/// App-scoped order history, newest first. In-memory until orders come
/// from an API. [clock] drives the delivery stages (injectable in tests).
class OrdersCubit extends Cubit<List<PlacedOrder>> {
  OrdersCubit({
    List<PlacedOrder> initial = const [],
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now,
       // Continue numbering after restored orders ("order-N").
       _seq = initial.fold(0, (n, o) => _max(n, o.id)),
       super(List.unmodifiable(initial));

  static int _max(int n, String id) {
    final v = int.tryParse(id.split('-').last) ?? 0;
    return v > n ? v : n;
  }

  final DateTime Function() clock;

  int _seq;

  List<PlacedOrder> withStatus(OrderStatus status) {
    final now = clock();
    return state.where((o) => o.statusAt(now) == status).toList();
  }

  PlacedOrder? byId(String id) {
    for (final o in state) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// Records a newly placed order (in progress, at the shop).
  PlacedOrder place(CheckoutOrder order, {String paidWith = ''}) {
    final placed = PlacedOrder(
      id: 'order-${++_seq}',
      order: order,
      placedAt: clock(),
      paidWith: paidWith,
    );
    emit(List.unmodifiable([placed, ...state]));
    return placed;
  }

  /// Cancels [id] if it hasn't left the shop; returns whether it did.
  // TODO: cancel (and refund) via the orders API.
  bool cancel(String id) {
    final order = byId(id);
    if (order == null || !order.canCancelAt(clock())) return false;
    emit(
      List.unmodifiable([
        for (final o in state) o.id == id ? o._cancelled(clock()) : o,
      ]),
    );
    return true;
  }

  /// Forgets every order (account deletion).
  void clear() => emit(const []);

  /// Confirms delivery now (moves the order to "Order completed").
  void markCompleted(String id) => emit(
    List.unmodifiable([
      for (final o in state) o.id == id ? o._delivered(clock()) : o,
    ]),
  );
}
