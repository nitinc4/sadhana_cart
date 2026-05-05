import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/chat/chat_model.dart';
import 'package:sadhana_cart/core/common%20services/chat_support/chat_service.dart';
import 'package:sadhana_cart/core/common%20services/chat_support/chat_gemini.dart';
import 'package:sadhana_cart/core/config/support_config.dart';

final chatProvider = StateNotifierProvider<ChatNotifier, List<Message>>(
  (ref) => ChatNotifier(ref),
);

class ChatNotifier extends StateNotifier<List<Message>> {
  final Ref ref;
  ChatNotifier(this.ref) : super([]);

  /// 🔹 Listen to all messages in a conversation
  Stream<List<Message>> listenMessages(String conversationId) {
    final stream = ChatService.getMessages(conversationId);
    stream.listen((messages) {
      state = messages; // update state whenever Firestore changes
    });
    return stream;
  }

  /// 🔹 Send a message into "messages" collection
  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String recipientId,
    required String recipientName,
    required String messageText,
  }) async {
    final message = Message(
      conversationId: conversationId,
      message: messageText,
      senderId: senderId,
      senderName: senderName,
      senderType: "user", // default user side
      recipientId: recipientId,
      recipientName: recipientName,
      status: "sent",
      timestamp: DateTime.now(),
    );

    // Optimistically update UI
    state = [...state, message];

    try {
      await ChatService.sendMessage(
        conversationId: conversationId,
        senderId: senderId,
        senderName: senderName,
        senderType: "user",
        recipientId: recipientId,
        recipientName: recipientName,
        message: messageText,
      );
      // If message was sent to support, generate an automated reply using Gemini
      if (recipientId == 'support' && supportApiKey.isNotEmpty) {
        // Fire-and-forget the assistant reply so UI isn't blocked
        ChatGemini.generateReply(messageText).then((reply) async {
          if (reply != null && reply.trim().isNotEmpty) {
            try {
              await ChatService.sendMessage(
                conversationId: conversationId,
                senderId: 'support',
                senderName: 'Support',
                senderType: 'admin',
                recipientId: senderId, // reply to original sender
                recipientName: senderName,
                message: reply,
              );
            } catch (_) {
              // ignore failures for assistant reply
            }
          }
        });
      }
    } catch (e) {
      // Rollback on failure
      state = state.where((m) => m != message).toList();
      rethrow;
    }
  }
}
