import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/utils/date_time_format.dart';
import '../cubit/orders_cubit.dart';

/// One stop on the delivery timeline ("Upbox Bag · Shop · 02:50 PM").
class TrackingStep extends Equatable {
  const TrackingStep({
    required this.icon,
    required this.title,
    required this.label,
    required this.time,
    required this.reached,
  });

  /// SVG asset; tinted white on a reached (black) step, black otherwise.
  final String icon;
  final String title;
  final String label;
  final String time;

  /// Whether the order has reached this step (black circle).
  final bool reached;

  @override
  List<Object?> get props => [icon, title, label, time, reached];
}

/// What Track Order shows for an order: courier + delivery progress.
class OrderTracking extends Equatable {
  const OrderTracking({
    required this.courierName,
    required this.courierRole,
    required this.courierPhoto,
    required this.steps,
  });

  final String courierName;
  final String courierRole;
  final String courierPhoto;
  final List<TrackingStep> steps;

  /// The Figma courier (Track Order 1:10538).
  // TODO: assign the real courier from the orders API.
  static const String demoCourierName = 'James';

  /// Figma's store step title ("Upbox Bag").
  static const String storeName = 'Upbox Bag';

  /// Builds the timeline for [order] as of [now]: shop (placed) → on the
  /// way (pickup) → the delivery address (arrival / ETA). Matches Figma
  /// for an order placed at 02:50 PM to "515 San Diego, California".
  factory OrderTracking.forOrder(PlacedOrder order, {required DateTime now}) {
    final stage = order.stageAt(now);
    return OrderTracking(
      courierName: demoCourierName,
      courierRole: 'Courier',
      courierPhoto: AppAssets.courierAvatar,
      steps: [
        TrackingStep(
          icon: AppAssets.trackStore,
          title: storeName,
          label: 'Shop',
          time: formatClock(order.placedAt),
          reached: true,
        ),
        TrackingStep(
          icon: AppAssets.trackBike,
          title: 'On the way',
          label: 'Delivery',
          time: formatClock(order.pickupAt),
          reached:
              stage == OrderStage.onTheWay || stage == OrderStage.delivered,
        ),
        TrackingStep(
          icon: AppAssets.trackPin,
          title: order.order.address.full,
          // Figma: "Houser" — the address's label (Home, Office…).
          label: switch (stage) {
            OrderStage.delivered => 'Delivered',
            OrderStage.cancelled => 'Cancelled',
            _ => order.order.address.label,
          },
          time: formatClock(order.arrivalAt),
          reached: stage == OrderStage.delivered,
        ),
      ],
    );
  }

  @override
  List<Object?> get props => [courierName, courierRole, courierPhoto, steps];
}
