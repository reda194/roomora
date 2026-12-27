import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../checkout/presentation/models/checkout_order.dart';

/// Where a placed order is in its lifecycle (Order history tabs).
enum OrderStatus { inProgress, completed }

/// Delivery stages shown on Track Order (Figma 1:10538).
/// [cancelled] is final and only possible from [atShop].
enum OrderStage { atShop, onTheWay, delivered, cancelled }

/// Server-side order data (backend `orders` table). Its presence marks an
/// order as real: status comes from the server, and the synthetic courier
/// timeline and tracking are not offered. Cancellation goes through
/// `POST /v1/orders/:id/cancel`.
class ServerOrderInfo extends Equatable {
  const ServerOrderInfo({
    required this.orderNumber,
    required this.status,
    required this.grandTotal,
    required this.currency,
    this.subtotal = 0,
    this.deliveryFee = 0,
    this.discountTotal = 0,
    this.taxTotal = 0,
    this.paymentStatus = 'pending_cod',
    this.customerNote = '',
  });

  /// `pending_cod`, `collected_cod`, `waived`, `refunded` (backend check
  /// constraint).
  final String paymentStatus;

  /// The note the customer left at checkout ('' if none).
  final String customerNote;

  /// Customer-facing payment line for cash on delivery.
  String get paymentStatusLabel => switch (paymentStatus) {
    'pending_cod' => status == 'cancelled' ? 'Not charged' : 'Pay on delivery',
    'collected_cod' => 'Paid in cash',
    'waived' => 'No payment due',
    'refunded' => 'Refunded',
    _ => paymentStatus,
  };

  /// The backend lets customers cancel until the store starts preparing
  /// the order.
  bool get isCancellable => status == 'placed' || status == 'confirmed';

  final double subtotal;
  final double deliveryFee;
  final double discountTotal;
  final double taxTotal;

  final String orderNumber;

  /// `placed`, `confirmed`, `processing`, `shipped`, `delivered`,
  /// `cancelled` (backend check constraint).
  final String status;

  /// Total as calculated by the server.
  final double grandTotal;
  final String currency;

  OrderStage get stage => switch (status) {
    'shipped' => OrderStage.onTheWay,
    'delivered' => OrderStage.delivered,
    'cancelled' => OrderStage.cancelled,
    _ => OrderStage.atShop,
  };

  /// Human label, e.g. "Processing".
  String get statusLabel =>
      status.isEmpty ? status : status[0].toUpperCase() + status.substring(1);

  @override
  List<Object?> get props => [
    orderNumber,
    status,
    grandTotal,
    currency,
    subtotal,
    deliveryFee,
    discountTotal,
    taxTotal,
    paymentStatus,
    customerNote,
  ];
}

/// An order the user has placed.
class PlacedOrder extends Equatable {
  const PlacedOrder({
    required this.id,
    required this.order,
    required this.placedAt,
    this.paidWith = '',
    this.deliveredAt,
    this.cancelledAt,
    this.server,
  });

  /// Set for orders loaded from the backend; `null` for demo orders.
  final ServerOrderInfo? server;

  bool get isServerOrder => server != null;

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

  bool get isCancelled =>
      cancelledAt != null || server?.stage == OrderStage.cancelled;

  DateTime get pickupAt => placedAt.add(pickupAfter);

  /// When it was (or is expected to be) delivered.
  DateTime get arrivalAt => deliveredAt ?? placedAt.add(deliveryAfter);

  OrderStage stageAt(DateTime now) {
    if (server case final s?) return s.stage;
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

  /// Demo orders can be cancelled until the courier picks them up; server
  /// orders while they are `placed` or `confirmed` (see
  /// [ServerOrderInfo.isCancellable]).
  bool canCancelAt(DateTime now) => switch (server) {
    final s? => s.isCancellable,
    null => stageAt(now) == OrderStage.atShop,
  };

  /// Live tracking needs courier data the backend does not provide.
  bool get canTrack => server == null;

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
    server,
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

  /// Cancels demo order [id] if it hasn't left the shop; returns whether it
  /// did. Server orders are cancelled through the API instead (see
  /// [updateServerOrder]).
  bool cancel(String id) {
    final order = byId(id);
    if (order == null || order.isServerOrder || !order.canCancelAt(clock())) {
      return false;
    }
    emit(
      List.unmodifiable([
        for (final o in state) o.id == id ? o._cancelled(clock()) : o,
      ]),
    );
    return true;
  }

  /// Adds an order the server just created, newest first. A repeated id
  /// (an idempotent retry returning the same order) replaces the old entry.
  void addServerOrder(PlacedOrder placed) => emit(
    List.unmodifiable([
      placed,
      for (final o in state)
        if (o.id != placed.id) o,
    ]),
  );

  /// Replaces the stored copy of a server order (e.g. after cancelling it),
  /// keeping its place in the list.
  void updateServerOrder(PlacedOrder updated) => emit(
    List.unmodifiable([
      for (final o in state) o.id == updated.id ? updated : o,
    ]),
  );

  /// Forgets every order (account deletion / sign-out).
  void clear() => emit(const []);

  /// Replaces the list with orders loaded from the server.
  void replaceAll(List<PlacedOrder> orders) => emit(List.unmodifiable(orders));

  /// Confirms delivery now (moves the order to "Order completed").
  void markCompleted(String id) => emit(
    List.unmodifiable([
      for (final o in state) o.id == id ? o._delivered(clock()) : o,
    ]),
  );
}
