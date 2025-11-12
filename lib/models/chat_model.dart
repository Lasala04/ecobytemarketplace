class Chat {
  final String id;
  final String itemId;
  final String buyerId;
  final String sellerId;
  final String lastMessage;
  final DateTime lastMessageAt;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  Chat({
    required this.id,
    required this.itemId,
    required this.buyerId,
    required this.sellerId,
    required this.lastMessage,
    required this.lastMessageAt,
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Chat.fromJson(Map<String, dynamic> json) {
    return Chat(
      id: json['id'],
      itemId: json['item_id'],
      buyerId: json['buyer_id'],
      sellerId: json['seller_id'],
      lastMessage: json['last_message'],
      lastMessageAt: DateTime.parse(json['last_message_at']),
      isArchived: json['is_archived'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'item_id': itemId,
      'buyer_id': buyerId,
      'seller_id': sellerId,
      'last_message': lastMessage,
      'last_message_at': lastMessageAt.toIso8601String(),
      'is_archived': isArchived,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final bool isRead;
  final DateTime? readAt; // NEW: Read receipt timestamp
  final bool isArchived;
  final List<MessageAttachment> attachments; // NEW: File attachments

  Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.text,
    required this.timestamp,
    this.isRead = false,
    this.readAt,
    this.isArchived = false,
    this.attachments = const [],
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'],
      chatId: json['chat_id'],
      senderId: json['sender_id'],
      text: json['text'],
      timestamp: DateTime.parse(json['timestamp']),
      isRead: json['is_read'] ?? false,
      readAt: json['read_at'] != null ? DateTime.parse(json['read_at']) : null,
      isArchived: json['is_archived'] ?? false,
      attachments: json['message_attachments'] != null
          ? (json['message_attachments'] as List)
          .map((attachment) => MessageAttachment.fromJson(attachment))
          .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'chat_id': chatId,
      'sender_id': senderId,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'is_read': isRead,
      'read_at': readAt?.toIso8601String(),
      'is_archived': isArchived,
    };
  }

  // NEW: Get message status for read receipts
  String get status {
    if (readAt != null) return 'read';
    if (timestamp != null) return 'delivered';
    return 'sent';
  }
}

// NEW: Message Attachment Model
class MessageAttachment {
  final String id;
  final String messageId;
  final String fileName;
  final String fileUrl;
  final String fileType;
  final int fileSize;
  final DateTime createdAt;

  MessageAttachment({
    required this.id,
    required this.messageId,
    required this.fileName,
    required this.fileUrl,
    required this.fileType,
    required this.fileSize,
    required this.createdAt,
  });

  factory MessageAttachment.fromJson(Map<String, dynamic> json) {
    return MessageAttachment(
      id: json['id'],
      messageId: json['message_id'],
      fileName: json['file_name'],
      fileUrl: json['file_url'],
      fileType: json['file_type'],
      fileSize: json['file_size'] ?? 0,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'message_id': messageId,
      'file_name': fileName,
      'file_url': fileUrl,
      'file_type': fileType,
      'file_size': fileSize,
      'created_at': createdAt.toIso8601String(),
    };
  }

  bool get isImage => fileType.startsWith('image/');
  bool get isDocument => !fileType.startsWith('image/');
}

// NEW: Typing Indicator Model
class TypingIndicator {
  final String chatId;
  final String userId;
  final bool isTyping;
  final DateTime updatedAt;

  TypingIndicator({
    required this.chatId,
    required this.userId,
    required this.isTyping,
    required this.updatedAt,
  });

  factory TypingIndicator.fromJson(Map<String, dynamic> json) {
    return TypingIndicator(
      chatId: json['chat_id'],
      userId: json['user_id'],
      isTyping: json['is_typing'] ?? false,
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'chat_id': chatId,
      'user_id': userId,
      'is_typing': isTyping,
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}