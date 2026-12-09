import '../../../../core/constants/app_assets.dart';

/// Kind of notification → icon in the black circle.
enum NotificationKind { purchase, delivery }

/// One entry in the Notification feed.
class AppNotification {
  const AppNotification({
    required this.kind,
    required this.title,
    required this.message,
    required this.dateLabel,
    required this.group,
  });

  final NotificationKind kind;
  final String title;
  final String message;

  /// Short date shown at the top right, e.g. "Jan 12".
  final String dateLabel;

  /// Section heading, e.g. "Today" / "Yesterday".
  final String group;

  String get icon => switch (kind) {
    NotificationKind.purchase => AppAssets.notifCart,
    NotificationKind.delivery => AppAssets.notifTruck,
  };

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) || message.toLowerCase().contains(q);
  }

  /// Placeholder feed from Figma (Notification, 1:10111). Figma's message
  /// typos ("witout", "Complate") are corrected.
  static const List<AppNotification> placeholders = [
    AppNotification(
      kind: NotificationKind.purchase,
      title: 'Purchase Completed!',
      message: _message,
      dateLabel: 'March 12',
      group: 'Today',
    ),
    AppNotification(
      kind: NotificationKind.purchase,
      title: 'Essentials',
      message: _message,
      dateLabel: 'Jan 12',
      group: 'Yesterday',
    ),
    AppNotification(
      kind: NotificationKind.delivery,
      title: 'Peripuls Official Bookstore',
      message: _message,
      dateLabel: 'Jan 12',
      group: 'Yesterday',
    ),
  ];

  static const String _message =
      'Earn point without making a purchase. Complete your first mission '
      'today!';
}
