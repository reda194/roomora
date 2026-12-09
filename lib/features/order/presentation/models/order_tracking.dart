import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_assets.dart';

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

  // TODO: fetch live tracking from the orders API; this is Figma's
  // placeholder content (Track Order 1:10538).
  static const demo = OrderTracking(
    courierName: 'James',
    courierRole: 'Courier',
    courierPhoto: AppAssets.courierAvatar,
    steps: [
      TrackingStep(
        icon: AppAssets.trackStore,
        title: 'Upbox Bag',
        label: 'Shop',
        time: '02:50 PM',
        reached: true,
      ),
      TrackingStep(
        icon: AppAssets.trackBike,
        title: 'On the way',
        label: 'Delivery',
        time: '03:20 PM',
        reached: true,
      ),
      TrackingStep(
        icon: AppAssets.trackPin,
        title: '515 San Diego, California',
        // Figma: "Houser" (copy slip).
        label: 'House',
        time: '03:45 PM',
        reached: false,
      ),
    ],
  );

  @override
  List<Object?> get props => [courierName, courierRole, courierPhoto, steps];
}
