import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/chat_service.dart';
import '../models/chat_model.dart';
import '../models/profile.dart';
import '../models/item.dart';
import '../services/item_service.dart';
import '../widgets/chat/message_bubble.dart';
import '../widgets/chat/typing_indicator.dart';
import '../widgets/chat/chat_message_input.dart';
import 'dart:typed_data';
import 'purchase_confirmation_screen.dart';

class ChatScreen extends StatefulWidget {
  final Chat chat;
  final Profile? otherUser;

  const ChatScreen({
    super.key,
    required this.chat,
    required this.otherUser,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatService _chatService = ChatService();
  final ItemService _itemService = ItemService();
  final List<Message> _messages = [];
  final List<TypingIndicator> _typingIndicators = [];
  bool _isLoading = true;
  String? _currentUserId;
  Item? _item;
  late RealtimeChannel _messagesChannel;
  late RealtimeChannel _typingChannel;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _currentUserId = Supabase.instance.client.auth.currentUser?.id;
    _loadItemDetails();
    _loadMessages();
    _setupRealtimeSubscriptions();
  }

  void _loadItemDetails() async {
    try {
      final item = await _itemService.fetchItemById(widget.chat.itemId);
      if (mounted) {
        setState(() {
          _item = item;
        });
      }
    } catch (e) {
      debugPrint('Error loading item details: $e');
    }
  }

  void _loadMessages() async {
    try {
      final messagesStream = _chatService.getMessagesStream(widget.chat.id);
      messagesStream.listen((messages) {
        if (mounted) {
          setState(() {
            _messages.clear();
            _messages.addAll(messages);
            _isLoading = false;
          });
        }
        // Scroll to bottom when new messages arrive
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToBottom();
        });

        // Mark messages as read when loaded
        _markMessagesAsRead();
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load messages: $e')),
        );
      }
    }
  }

  void _setupRealtimeSubscriptions() {
    // Messages subscription
    _messagesChannel = Supabase.instance.client.channel('messages_${widget.chat.id}');
    _messagesChannel.on(
      RealtimeListenTypes.postgresChanges,
      ChannelFilter(
        event: '*',
        schema: 'public',
        table: 'messages',
        filter: 'chat_id=eq.${widget.chat.id}',
      ),
          (payload, [ref]) {
        debugPrint('🟡 Real-time message update: $payload');
        _loadMessages(); // Refresh messages
      },
    ).subscribe();

    // Typing indicators subscription
    _typingChannel = Supabase.instance.client.channel('typing_${widget.chat.id}');
    _typingChannel.on(
      RealtimeListenTypes.postgresChanges,
      ChannelFilter(
        event: '*',
        schema: 'public',
        table: 'typing_indicators',
        filter: 'chat_id=eq.${widget.chat.id}',
      ),
          (payload, [ref]) {
        debugPrint('🟡 Real-time typing update: $payload');
        _handleTypingUpdate(payload);
      },
    ).subscribe();

    // Load initial typing indicators
    _loadTypingIndicators();
  }

  // Handle typing indicator updates
  void _handleTypingUpdate(dynamic payload) {
    final typingData = payload.newRecord ?? payload.oldRecord;
    if (typingData == null) return;

    final typingIndicator = TypingIndicator.fromJson(typingData);

    if (mounted) {
      setState(() {
        if (typingIndicator.userId == _currentUserId) return; // Don't show own typing

        if (typingIndicator.isTyping) {
          // Add or update typing indicator
          final existingIndex = _typingIndicators.indexWhere(
                  (indicator) => indicator.userId == typingIndicator.userId
          );
          if (existingIndex == -1) {
            _typingIndicators.add(typingIndicator);
          } else {
            _typingIndicators[existingIndex] = typingIndicator;
          }
        } else {
          // Remove typing indicator
          _typingIndicators.removeWhere(
                  (indicator) => indicator.userId == typingIndicator.userId
          );
        }
      });
    }
  }

  // Load current typing indicators
  void _loadTypingIndicators() async {
    try {
      final typingStream = _chatService.getTypingIndicatorsStream(widget.chat.id);
      typingStream.listen((indicators) {
        if (mounted) {
          setState(() {
            _typingIndicators.clear();
            _typingIndicators.addAll(
                indicators.where((indicator) => indicator.userId != _currentUserId)
            );
          });
        }
      });
    } catch (e) {
      debugPrint('Error loading typing indicators: $e');
    }
  }

  // Enhanced mark messages as read
  void _markMessagesAsRead() async {
    if (_currentUserId == null) return;

    try {
      await _chatService.markMessagesAsRead(widget.chat.id, _currentUserId!);
    } catch (e) {
      debugPrint('Error marking messages as read: $e');
    }
  }

  // Handle typing events
  void _handleTypingStart() {
    _chatService.updateTypingIndicator(widget.chat.id, true);
  }

  void _handleTypingStop() {
    _chatService.updateTypingIndicator(widget.chat.id, false);
  }

  // Update the file upload handler in your chat_screen.dart
  void _handleFileUpload(Uint8List fileBytes, String fileName) async {
    try {
      // Show uploading snackbar
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 12),
              Text('Uploading $fileName...'),
            ],
          ),
          duration: const Duration(seconds: 5),
        ),
      );

      await _chatService.sendMessageWithFile(widget.chat.id, '', fileBytes, fileName);

      // Remove the uploading snackbar
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$fileName sent successfully')),
      );

    } catch (e) {
      // Remove the uploading snackbar
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send file: $e')),
        );
      }
    }
  }

  // FIXED: Purchase button method - now returns Widget
  Widget _buildPurchaseButton() {
    final isBuyer = _currentUserId != _item?.sellerId;
    final itemAvailable = _item?.isAvailable == true;
    final hasActiveSale = _hasActiveSale();

    // Only show purchase button if:
    // - User is the buyer (not seller)
    // - Item is available
    // - No active sale exists for this item
    if (isBuyer && itemAvailable && !hasActiveSale) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Card(
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.shopping_cart, color: Colors.green),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ready to purchase this item?',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Confirm your purchase and coordinate meetup details',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _initiatePurchase,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Make Purchase'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  bool _hasActiveSale() {
    // You might want to check if there's already an active sale for this item
    // This is a placeholder - implement based on your sales data
    return false;
  }

  void _initiatePurchase() {
    if (_item == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: PurchaseConfirmationScreen(
                item: _item!,
                sellerId: _item!.sellerId,
                chatId: widget.chat.id,
              ),
            ),
          ],
        ),
      ),
    ).then((purchaseCompleted) {
      if (purchaseCompleted == true) {
        // Refresh item details to reflect sold status
        _loadItemDetails();

        // Send automatic message about purchase
        _sendPurchaseMessage();
      }
    });
  }

  void _sendPurchaseMessage() async {
    try {
      await _chatService.sendMessage(
        widget.chat.id,
        "I've confirmed the purchase! Let's coordinate the meetup details. 🎉",
      );
    } catch (e) {
      debugPrint('Failed to send purchase message: $e');
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.minScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final otherUser = widget.otherUser;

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
              backgroundImage: otherUser?.photoUrl != null
                  ? NetworkImage(otherUser!.photoUrl!)
                  : null,
              child: otherUser?.photoUrl == null
                  ? const Icon(Icons.person, color: Colors.black, size: 18)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    otherUser?.fullName ?? otherUser?.email ?? 'Unknown User',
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
        bottom: _item != null
            ? PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: _buildItemPreview(colorScheme),
        )
            : null,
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
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            )
                : Column(
              children: [
                // FIXED: Use _buildPurchaseButton() directly
                _buildPurchaseButton(),

                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    reverse: false,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final isMe = message.senderId == _currentUserId;

                      return MessageBubble(
                        message: message,
                        isOwn: isMe,
                        onImageTap: (imageUrl) {
                          _showImagePreview(imageUrl);
                        },
                      );
                    },
                  ),
                ),

                // Typing indicator
                if (_typingIndicators.isNotEmpty)
                  TypingIndicatorWidget(
                    typingUsers: _typingIndicators,
                    otherUserName: otherUser?.fullName ?? 'Someone',
                  ),
              ],
            ),
          ),

          // Message input
          ChatMessageInput(
            chatId: widget.chat.id,
            onSendMessage: (text) async {
              try {
                await _chatService.sendMessage(widget.chat.id, text);
                _scrollToBottom();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to send message: $e')),
                  );
                }
              }
            },
            onTypingStart: _handleTypingStart,
            onTypingStop: _handleTypingStop,
            onFileUpload: _handleFileUpload,
          ),
        ],
      ),
    );
  }

  // Image preview method
  void _showImagePreview(String imageUrl) {
    // TODO: Implement full-screen image preview
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Image.network(imageUrl),
      ),
    );
  }

  Widget _buildItemPreview(ColorScheme colorScheme) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surface.withOpacity(0.8),
        border: Border(
          top: BorderSide(color: colorScheme.primary.withOpacity(0.2)),
          bottom: BorderSide(color: colorScheme.primary.withOpacity(0.2)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              image: _item!.imageUrls.isNotEmpty
                  ? DecorationImage(
                image: NetworkImage(_item!.imageUrls.first),
                fit: BoxFit.cover,
              )
                  : null,
              color: colorScheme.primary.withOpacity(0.1),
            ),
            child: _item!.imageUrls.isEmpty
                ? Icon(Icons.image, size: 24, color: colorScheme.primary)
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: SizedBox(
              height: 46,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  SizedBox(
                    height: 20,
                    child: Text(
                      _item!.title,
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(
                    height: 20,
                    child: Row(
                      children: [
                        Text(
                          '₱${_item!.price.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _item!.condition,
                            style: TextStyle(
                              color: colorScheme.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _messagesChannel.unsubscribe();
    _typingChannel.unsubscribe();
    _scrollController.dispose();
    super.dispose();
  }
}