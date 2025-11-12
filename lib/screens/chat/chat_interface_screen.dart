import 'package:flutter/material.dart';
import 'dart:typed_data'; // Add this import for Uint8List
import 'package:supabase_flutter/supabase_flutter.dart'; // Add Supabase import
import '../../models/chat_model.dart';
import '../../services/chat_service.dart';
import '../../widgets/chat/message_bubble.dart';
import '../../widgets/chat/typing_indicator.dart';
import '../../widgets/chat/chat_message_input.dart';
import '../image_preview_screen.dart'; // Import your image preview screen

class ChatInterfaceScreen extends StatefulWidget {
  final String chatId;
  final String? otherUserName;
  final String? otherUserPhotoUrl;

  const ChatInterfaceScreen({
    super.key,
    required this.chatId,
    this.otherUserName,
    this.otherUserPhotoUrl,
  });

  @override
  State<ChatInterfaceScreen> createState() => ChatInterfaceScreenState();
}

class ChatInterfaceScreenState extends State<ChatInterfaceScreen> {
  final ChatService _chatService = ChatService();
  List<Message> _messages = []; // Remove 'final' to allow reassignment
  List<TypingIndicator> _typingIndicators = []; // Remove 'final' to allow reassignment
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = true;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _getCurrentUserId();
    _loadMessages();
    _setupRealtimeSubscription();
  }

  void _getCurrentUserId() {
    // Get current user ID from Supabase auth
    try {
      _currentUserId = Supabase.instance.client.auth.currentUser?.id;
    } catch (e) {
      // Use debugPrint instead of print for production
      debugPrint('Error getting current user ID: $e');
    }
  }

  void _loadMessages() async {
    try {
      setState(() => _isLoading = true);

      // Use the correct method name from your ChatService
      final messages = await _chatService.getMessagesStream(widget.chatId).first;

      setState(() {
        _messages = List<Message>.from(messages); // Use assignment instead of clear/addAll
        _isLoading = false;
      });

      _scrollToBottom();
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load messages: $e')),
        );
      }
    }
  }

  void _setupRealtimeSubscription() {
    // Set up real-time messaging using your existing chat service
    _chatService.getMessagesStream(widget.chatId).listen((messages) {
      if (mounted) {
        setState(() {
          // FIX: Use assignment instead of clear() + addAll() to avoid concurrent modification
          _messages = List<Message>.from(messages);
        });
        _scrollToBottom();
      }
    });

    // Set up typing indicators if your service supports it
    try {
      _chatService.getTypingIndicatorsStream(widget.chatId).listen((indicators) {
        if (mounted) {
          setState(() {
            // FIX: Use assignment instead of clear() + addAll() to avoid concurrent modification
            _typingIndicators = List<TypingIndicator>.from(
                indicators.where((indicator) => indicator.userId != _currentUserId)
            );
          });
        }
      });
    } catch (e) {
      // Use debugPrint instead of print for production
      debugPrint('Typing indicators not available: $e');
    }
  }

  void _handleSendMessage(String text) async {
    if (text.trim().isEmpty) return;

    try {
      await _chatService.sendMessage(widget.chatId, text);
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send message: $e')),
        );
      }
    }
  }

  void _handleTypingStart() {
    try {
      _chatService.updateTypingIndicator(widget.chatId, true);
    } catch (e) {
      // Use debugPrint instead of print for production
      debugPrint('Typing start error: $e');
    }
  }

  void _handleTypingStop() {
    try {
      _chatService.updateTypingIndicator(widget.chatId, false);
    } catch (e) {
      // Use debugPrint instead of print for production
      debugPrint('Typing stop error: $e');
    }
  }

  void _handleFileUpload(Uint8List fileBytes, String fileName) async {
    try {
      await _chatService.sendMessageWithFile(
          widget.chatId,
          '',
          fileBytes,
          fileName
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send file: $e')),
        );
      }
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: colorScheme.primary,
              backgroundImage: widget.otherUserPhotoUrl != null
                  ? NetworkImage(widget.otherUserPhotoUrl!)
                  : null,
              child: widget.otherUserPhotoUrl == null
                  ? const Icon(Icons.person, color: Colors.white, size: 18)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.otherUserName ?? 'Unknown User',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Online',
                    style: TextStyle(
                      color: Colors.green,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        iconTheme: IconThemeData(color: colorScheme.primary),
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty && _typingIndicators.isEmpty
                ? const Center(
              child: Text(
                'No messages yet. Start the conversation!',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            )
                : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final isMe = message.senderId == _currentUserId;

                      return MessageBubble(
                        message: message,
                        isOwn: isMe,
                        onImageTap: (imageUrl) {
                          // Navigate to your image preview screen
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ImagePreviewScreen(
                                imageUrl: imageUrl,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                // Typing indicator using your existing widget
                if (_typingIndicators.isNotEmpty)
                  TypingIndicatorWidget(
                    typingUsers: _typingIndicators,
                    otherUserName: widget.otherUserName ?? 'Someone',
                  ),
              ],
            ),
          ),
          // Message input using your existing widget
          ChatMessageInput(
            chatId: widget.chatId,
            onSendMessage: _handleSendMessage,
            onTypingStart: _handleTypingStart,
            onTypingStop: _handleTypingStop,
            onFileUpload: _handleFileUpload,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}