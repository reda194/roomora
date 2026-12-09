import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// One message in a courier chat.
class ChatMessage extends Equatable {
  const ChatMessage({
    required this.text,
    required this.fromCourier,
    required this.at,
  });

  final String text;
  final bool fromCourier;
  final DateTime at;

  @override
  List<Object?> get props => [text, fromCourier, at];
}

/// App-scoped courier chats, one thread per order id. In-memory and
/// scripted until a messaging backend exists.
class CourierChatCubit extends Cubit<Map<String, List<ChatMessage>>> {
  CourierChatCubit() : super(const {});

  // TODO: replace the scripted messages with a real messaging service.
  static String greeting(String courierName) =>
      "Hi, I'm $courierName, your courier. I'll message you when I'm close.";
  static const String autoReply = "Thanks! Got it — I'll keep you posted.";

  void clear() => emit(const {});

  List<ChatMessage> thread(String orderId) => state[orderId] ?? const [];

  /// Starts the thread with the courier's greeting (once).
  void start(
    String orderId, {
    required String courierName,
    required DateTime at,
  }) {
    if (state.containsKey(orderId)) return;
    _append(
      orderId,
      ChatMessage(text: greeting(courierName), fromCourier: true, at: at),
    );
  }

  /// Sends the user's message; blank messages are ignored.
  void send(String orderId, String text, {required DateTime at}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _append(orderId, ChatMessage(text: trimmed, fromCourier: false, at: at));
  }

  void receive(String orderId, String text, {required DateTime at}) =>
      _append(orderId, ChatMessage(text: text, fromCourier: true, at: at));

  void _append(String orderId, ChatMessage m) => emit(
    Map.unmodifiable({
      ...state,
      orderId: List<ChatMessage>.unmodifiable([...thread(orderId), m]),
    }),
  );
}
