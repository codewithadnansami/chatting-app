import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/message_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Send Message
  Future<void> sendMessage(String chatId, MessageModel message) async {
    try {
      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .add(message.toMap());

      // Update last message in chat document
      await _firestore.collection('chats').doc(chatId).update({
        'lastMessage': message.content,
        'lastMessageTime': message.timestamp.millisecondsSinceEpoch,
      });
    } catch (e) {
      rethrow;
    }
  }

  // Get Messages Stream
  Stream<List<MessageModel>> getMessages(String chatId) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => MessageModel.fromMap(doc.data())).toList();
    });
  }

  // Create or Get Chat Room ID
  Future<String> getChatId(String user1, String user2) async {
    List<String> ids = [user1, user2];
    ids.sort();
    String chatId = ids.join('_');
    
    // Check if chat exists, if not create it
    final chatDoc = await _firestore.collection('chats').doc(chatId).get();
    if (!chatDoc.exists) {
      await _firestore.collection('chats').doc(chatId).set({
        'id': chatId,
        'participants': ids,
        'lastMessage': '',
        'lastMessageTime': DateTime.now().millisecondsSinceEpoch,
      });
    }
    
    return chatId;
  }

  // Clear all messages in a chat
  Future<void> clearChat(String chatId) async {
    final messages = await _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .get();

    final batch = _firestore.batch();
    for (var doc in messages.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();

    // Reset last message
    await _firestore.collection('chats').doc(chatId).update({
      'lastMessage': '',
      'lastMessageTime': DateTime.now().millisecondsSinceEpoch,
    });
  }

  // Delete the entire chat document (and optionally its messages)
  Future<void> deleteChat(String chatId) async {
    // In Firestore, deleting a document doesn't delete its subcollections automatically.
    // However, for this app's logic, deleting the chat doc removes it from the list.
    await clearChat(chatId); // First clear messages
    await _firestore.collection('chats').doc(chatId).delete();
  }
}
