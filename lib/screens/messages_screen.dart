import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/chat_service.dart';
import '../models/chat_model.dart';
import '../models/profile.dart';
import '../services/profile_service.dart';
import 'chat_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> with SingleTickerProviderStateMixin {
  final ChatService _chatService = ChatService();
  final ProfileService _profileService = ProfileService();
  late TabController _tabController;

  List<Chat> _activeChats = [];
  List<Chat> _archivedChats = [];
  bool _isLoading = true;
  String? _currentUserId;
  late RealtimeChannel _realtimeChannel;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _currentUserId = Supabase.instance.client.auth.currentUser?.id;
    _loadChats();

    // Set up real-time subscription for new messages
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    _realtimeChannel = Supabase.instance.client.channel('chats');

    _realtimeChannel.on(
      RealtimeListenTypes.postgresChanges,
      ChannelFilter(
        event: '*',
        schema: 'public',
        table: 'chats',
      ),
          (payload, [ref]) {
        // Refresh chats when there are changes
        _loadChats();
      },
    ).subscribe();
  }

  Future<void> _loadChats() async {
    if (_currentUserId == null) return;

    setState(() => _isLoading = true);
    try {
      final allChats = await _chatService.getUserChats();
      setState(() {
        _activeChats = allChats.where((chat) => !chat.isArchived).toList();
        _archivedChats = allChats.where((chat) => chat.isArchived).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load chats: $e')),
        );
      }
    }
  }

  Future<Profile?> _getOtherUserProfile(Chat chat) async {
    final otherUserId = chat.buyerId == _currentUserId ? chat.sellerId : chat.buyerId;
    return await _profileService.fetchProfileById(otherUserId);
  }

  Future<void> _archiveChat(Chat chat) async {
    try {
      await _chatService.archiveChat(chat.id);
      await _loadChats(); // Refresh the list
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chat archived')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to archive chat: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: [
            colorScheme.primary.withAlpha(51), // Equivalent to 0.2 opacity
            colorScheme.surface
          ],
          center: const Alignment(0.3, -0.7),
          radius: 1.5,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text('Messages', style: TextStyle(
              color: colorScheme.primary,
              fontWeight: FontWeight.bold,
              fontSize: 25
          )),
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: colorScheme.primary,
            labelColor: colorScheme.primary,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(text: 'Active'),
              Tab(text: 'Archived'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildChatsList(_activeChats, false),
            _buildChatsList(_archivedChats, true),
          ],
        ),
      ),
    );
  }

  Widget _buildChatsList(List<Chat> chats, bool isArchived) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (chats.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 80,
              color: Colors.white.withAlpha(77), // Equivalent to 0.3 opacity
            ),
            const SizedBox(height: 16),
            Text(
              isArchived ? 'No archived chats' : 'No active chats',
              style: TextStyle(
                color: Colors.white.withAlpha(179), // Equivalent to 0.7 opacity
                fontSize: 18,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
      separatorBuilder: (_, __) => const Divider(color: Colors.white12, thickness: 1),
      itemCount: chats.length,
      itemBuilder: (context, index) {
        return _buildChatItem(chats[index], isArchived);
      },
    );
  }

  Widget _buildChatItem(Chat chat, bool isArchived) {
    return FutureBuilder<Profile?>(
      future: _getOtherUserProfile(chat),
      builder: (context, snapshot) {
        final otherUser = snapshot.data;
        final colorScheme = Theme.of(context).colorScheme;

        return ListTile(
          onTap: () => _openChat(chat, otherUser),
          leading: CircleAvatar(
            backgroundColor: colorScheme.primary,
            backgroundImage: otherUser?.photoUrl != null
                ? NetworkImage(otherUser!.photoUrl!)
                : null,
            child: otherUser?.photoUrl == null
                ? Icon(Icons.person, color: Colors.black)
                : null,
          ),
          title: Row(
            children: [
              Text(
                otherUser?.fullName ?? otherUser?.email ?? 'Unknown User',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              ),
              if (isArchived) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.grey.withAlpha(77), // Equivalent to 0.3 opacity
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Archived',
                    style: TextStyle(fontSize: 10, color: Colors.white70),
                  ),
                ),
              ],
            ],
          ),
          subtitle: Text(
            chat.lastMessage,
            style: const TextStyle(color: Colors.white70),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatTime(chat.lastMessageAt),
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
              if (!isArchived) ...[
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: () => _showArchiveDialog(chat),
                  child: Icon(
                    Icons.archive_outlined,
                    size: 16,
                    color: Colors.white54,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _openChat(Chat chat, Profile? otherUser) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          chat: chat,
          otherUser: otherUser,
        ),
      ),
    ).then((_) => _loadChats()); // Refresh when returning
  }

  void _showArchiveDialog(Chat chat) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text('Archive Chat', style: TextStyle(color: Colors.white)),
        content: const Text(
          'This chat will be moved to archived. You can always find it later.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _archiveChat(chat);
            },
            child: const Text('Archive', style: TextStyle(color: Colors.orange)),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inDays == 0) {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${time.month}/${time.day}';
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _realtimeChannel.unsubscribe();
    super.dispose();
  }
}