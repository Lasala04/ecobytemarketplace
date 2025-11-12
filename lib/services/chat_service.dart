import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:typed_data';
import '../models/chat_model.dart';
import 'file_upload_service.dart';

class ChatService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final FileUploadService _fileUploadService = FileUploadService();

  // Start or get existing chat
  Future<Chat> startChat(String itemId, String sellerId) async {
    final buyerId = _supabase.auth.currentUser?.id;
    print('🟡 ChatService.startChat() called');
    print('🟡 Item ID: $itemId');
    print('🟡 Seller ID: $sellerId');
    print('🟡 Buyer ID: $buyerId');

    if (buyerId == null) {
      print('❌ User not authenticated');
      throw Exception('User not authenticated');
    }

    try {
      // Check if chat already exists
      print('🟡 Checking for existing chat...');
      final existingChat = await _supabase
          .from('chats')
          .select()
          .eq('item_id', itemId)
          .eq('buyer_id', buyerId)
          .eq('seller_id', sellerId)
          .maybeSingle();

      if (existingChat != null) {
        print('✅ Found existing chat: ${existingChat['id']}');
        return Chat.fromJson(existingChat);
      }

      print('🟡 No existing chat found, creating new chat...');
      // Create new chat
      final newChat = await _supabase
          .from('chats')
          .insert({
        'item_id': itemId,
        'buyer_id': buyerId,
        'seller_id': sellerId,
        'last_message': 'Chat started',
        'last_message_at': DateTime.now().toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      })
          .select()
          .single();

      print('✅ New chat created: ${newChat['id']}');
      return Chat.fromJson(newChat);
    } catch (e, stackTrace) {
      print('❌ Error in ChatService.startChat: $e');
      print('❌ Stack trace: $stackTrace');
      rethrow;
    }
  }

  // Send message - ENHANCED with file attachments
  Future<Message> sendMessage(String chatId, String text, {List<String>? fileUrls}) async {
    final senderId = _supabase.auth.currentUser?.id;
    if (senderId == null) throw Exception('User not authenticated');

    print('🟡 Sending message to chat: $chatId');

    // Insert message
    final message = await _supabase
        .from('messages')
        .insert({
      'chat_id': chatId,
      'sender_id': senderId,
      'text': text,
      'timestamp': DateTime.now().toIso8601String(),
      'is_read': false,
    })
        .select()
        .single();

    print('✅ Message sent successfully: ${message['id']}');

    // Add file attachments if any
    if (fileUrls != null && fileUrls.isNotEmpty) {
      for (final fileUrl in fileUrls) {
        final fileName = fileUrl.split('/').last;
        await _supabase
            .from('message_attachments')
            .insert({
          'message_id': message['id'],
          'file_url': fileUrl,
          'file_name': fileName,
          'file_type': _getFileType(fileUrl),
          'file_size': 0,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
      print('✅ File attachments added: ${fileUrls.length} files');
    }

    // Update chat's last message
    final lastMessageText = text.isEmpty && fileUrls != null
        ? 'Sent ${fileUrls.length} ${fileUrls.length == 1 ? 'file' : 'files'}'
        : text;

    await _supabase
        .from('chats')
        .update({
      'last_message': lastMessageText,
      'last_message_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    })
        .eq('id', chatId);

    print('✅ Chat last message updated');

    // Get full message with attachments
    final fullMessage = await _supabase
        .from('messages')
        .select('''
          *,
          message_attachments(*)
        ''')
        .eq('id', message['id'])
        .single();

    return Message.fromJson(fullMessage);
  }

  // Upload file and send message with attachment
  Future<Message> sendMessageWithFile(String chatId, String text, Uint8List fileBytes, String fileName) async {
    try {
      // Upload file to Supabase storage
      final fileUrl = await _fileUploadService.uploadChatFile(chatId, fileBytes, fileName);

      // Send message with file attachment
      return await sendMessage(chatId, text, fileUrls: [fileUrl]);
    } catch (e) {
      print('❌ Error sending message with file: $e');
      rethrow;
    }
  }

  // Helper method to send message with List<int> (for backward compatibility)
  Future<Message> sendMessageWithFileBytes(String chatId, String text, List<int> fileBytes, String fileName) async {
    return sendMessageWithFile(chatId, text, Uint8List.fromList(fileBytes), fileName);
  }

  // Get user's chats
  Future<List<Chat>> getUserChats() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final chats = await _supabase
        .from('chats')
        .select()
        .or('buyer_id.eq.$userId,seller_id.eq.$userId')
        .order('last_message_at', ascending: false);

    return (chats as List).map((json) => Chat.fromJson(json)).toList();
  }

  // Get messages for chat - ENHANCED with attachments
  Stream<List<Message>> getMessagesStream(String chatId) {
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('chat_id', chatId)
        .order('timestamp', ascending: true)
        .map((messages) => messages.map((json) => Message.fromJson(json)).toList());
  }

  // Archive chat
  Future<void> archiveChat(String chatId) async {
    await _supabase
        .from('chats')
        .update({'is_archived': true, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', chatId);
  }

  // Mark single message as read
  Future<void> markMessageAsRead(String messageId) async {
    await _supabase
        .from('messages')
        .update({'read_at': DateTime.now().toIso8601String()})
        .eq('id', messageId)
        .is_('read_at', null);
  }

  // Mark messages as read with read receipts
  Future<void> markMessagesAsRead(String chatId, String userId) async {
    await _supabase
        .from('messages')
        .update({
      'read_at': DateTime.now().toIso8601String(),
      'is_read': true
    })
        .eq('chat_id', chatId)
        .neq('sender_id', userId)
        .is_('read_at', null);
  }

  // Typing indicator methods
  Future<void> updateTypingIndicator(String chatId, bool isTyping) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    await _supabase
        .from('typing_indicators')
        .upsert({
      'chat_id': chatId,
      'user_id': userId,
      'is_typing': isTyping,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  // Get typing indicators stream
  Stream<List<TypingIndicator>> getTypingIndicatorsStream(String chatId) {
    return _supabase
        .from('typing_indicators')
        .stream(primaryKey: ['chat_id', 'user_id'])
        .eq('chat_id', chatId)
        .map((indicators) => indicators.map((json) => TypingIndicator.fromJson(json)).toList());
  }

  // Enhanced helper method to determine file type
  String _getFileType(String fileUrl) {
    final extension = fileUrl.split('.').last.toLowerCase();

    // Image types
    if (['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'svg'].contains(extension)) {
      return 'image';
    }
    // Document types
    else if (['pdf'].contains(extension)) {
      return 'pdf';
    }
    else if (['doc', 'docx'].contains(extension)) {
      return 'document';
    }
    else if (['xls', 'xlsx'].contains(extension)) {
      return 'spreadsheet';
    }
    else if (['zip', 'rar', '7z'].contains(extension)) {
      return 'archive';
    }
    else {
      return 'file';
    }
  }
}