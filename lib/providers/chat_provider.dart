import 'package:flutter/material.dart';
import '../models/message_model.dart';
import '../services/chat_service.dart';

class ChatProvider with ChangeNotifier {
  final ChatService _chatService = ChatService();

  List<MessageModel> _messages = [];
  bool _isLoading = false;

  List<MessageModel> get messages => _messages;
  bool get isLoading => _isLoading;

  Stream<List<MessageModel>> getMessages(String chatId) {
    return _chatService.getMessages(chatId);
  }

  Future<void> sendMessage(String chatId, String senderId, String receiverId, String content, MessageType type) async {
    final message = MessageModel(
      id: '', // Firestore will generate this
      senderId: senderId,
      receiverId: receiverId,
      content: content,
      type: type,
      timestamp: DateTime.now(),
      isRead: false,
    );

    try {
      await _chatService.sendMessage(chatId, message);
    } catch (e) {
      rethrow;
    }
  }

  Future<String> getChatId(String user1, String user2) async {
    return await _chatService.getChatId(user1, user2);
  }
}
