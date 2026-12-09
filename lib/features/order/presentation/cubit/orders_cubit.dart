import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../checkout/presentation/models/checkout_order.dart';

/// Where a placed order is in its lifecycle (Order history tabs).
enum OrderStatus { inProgress, completed }

/// An order the user has placed.
class PlacedOrder extends Equatable {
  const PlacedOrder({
    required this.id,
    required this.order,
    required this.placedAt,
    this.status = OrderStatus.inProgress,
  });

  final String id;
  final CheckoutOrder order;
  final DateTime placedAt;
  final OrderStatus status;

  PlacedOrder copyWith({OrderStatus? status}) => PlacedOrder(
    id: id,
    order: order,
    placedAt: placedAt,
    status: status ?? this.status,
  );

  @override
  List<Object?> get props => [id, status];
}

/// App-scoped order history, newest first. In-memory until orders come
/// from an API.
class OrdersCubit extends Cubit<List<PlacedOrder>> {
  OrdersCubit([List<PlacedOrder> initial = const []])
    : super(List.unmodifiable(initial));

  int _seq = 0;

  List<PlacedOrder> withStatus(OrderStatus status) =>
      state.where((o) => o.status == status).toList();

  /// Records a newly placed order (status: in progress).
  PlacedOrder place(CheckoutOrder order, {DateTime? at}) {
    final placed = PlacedOrder(
      id: 'order-${++_seq}',
      order: order,
      placedAt: at ?? DateTime.now(),
    );
    emit(List.unmodifiable([placed, ...state]));
    return placed;
  }

  void markCompleted(String id) => emit(
    List.unmodifiable([
      for (final o in state)
        o.id == id ? o.copyWith(status: OrderStatus.completed) : o,
    ]),
  );
}
