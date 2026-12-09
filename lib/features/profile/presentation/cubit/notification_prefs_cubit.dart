import 'package:flutter_bloc/flutter_bloc.dart';

/// Kinds of notifications the user can switch on or off.
enum NotificationTopic {
  orderUpdates('Order updates', 'Confirmations, delivery and courier messages'),
  promotions('Deals & promotions', 'Vouchers and price drops on favorites'),
  newCollections('New collections', 'When new furniture arrives'),
  aiPicks('AI Roomora picks', 'Personal recommendations from AI Roomora'),
  email('Email notifications', 'Also send these by email');

  const NotificationTopic(this.label, this.description);

  final String label;
  final String description;
}

/// App-scoped notification preferences (all on by default except email).
// TODO: sync with the notifications API and the OS permission prompt.
class NotificationPrefsCubit extends Cubit<Map<NotificationTopic, bool>> {
  NotificationPrefsCubit([Map<NotificationTopic, bool>? initial])
    : super(
        Map.unmodifiable(
          initial ??
              {
                for (final t in NotificationTopic.values)
                  t: t != NotificationTopic.email,
              },
        ),
      );

  bool isOn(NotificationTopic topic) => state[topic] ?? false;

  void set(NotificationTopic topic, bool on) =>
      emit(Map.unmodifiable({...state, topic: on}));
}
