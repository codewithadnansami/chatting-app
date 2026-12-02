enum MessageType { text, image, audio, video }

class MessageModel {
  final String id;
  final String senderId;
  final String receiverId;
  final String content;
  final MessageType type;
  final DateTime timestamp;
  final bool isRead;
  final Map<String, String>? reactions;
  final String? replyToId;
  final String? replyToContent;
  final String? replyToUser;

  MessageModel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.content,
    required this.type,
    required this.timestamp,
    required this.isRead,
    this.reactions,
    this.replyToId,
    this.replyToContent,
    this.replyToUser,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'receiverId': receiverId,
      'content': content,
      'type': type.name,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'isRead': isRead,
      'reactions': reactions ?? {},
      'replyToId': replyToId,
      'replyToContent': replyToContent,
      'replyToUser': replyToUser,
    };
  }

  factory MessageModel.fromMap(Map<String, dynamic> map) {
    return MessageModel(
      id: map['id'] ?? '',
      senderId: map['senderId'] ?? '',
      receiverId: map['receiverId'] ?? '',
      content: map['content'] ?? '',
      type: MessageType.values.byName(map['type'] ?? 'text'),
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] ?? 0),
      isRead: map['isRead'] ?? false,
      reactions: Map<String, String>.from(map['reactions'] ?? {}),
      replyToId: map['replyToId'],
      replyToContent: map['replyToContent'],
      replyToUser: map['replyToUser'],
    );
  }
}
