import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/item.dart';
import '../models/profile.dart';
import '../services/item_service.dart';
import '../services/profile_service.dart';
import '../services/chat_service.dart';
import '../services/sale_service.dart'; // ADD THIS IMPORT
import 'chat_screen.dart';
import 'purchase_history_screen.dart'; // ADD THIS IMPORT

class ItemDetailScreen extends StatefulWidget {
  final String itemId;

  const ItemDetailScreen({
    Key? key,
    required this.itemId,
  }) : super(key: key);

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  final ItemService _itemService = ItemService();
  final ProfileService _profileService = ProfileService();
  final ChatService _chatService = ChatService();
  final SaleService _saleService = SaleService(); // ADD THIS

  Item? _item;
  Profile? _sellerProfile;
  bool _isLoading = true;
  int _currentImageIndex = 0;
  bool _isStartingChat = false;
  bool _isPurchasing = false; // ADD THIS

  @override
  void initState() {
    super.initState();
    _loadItemAndSeller();
  }

  Future<void> _loadItemAndSeller() async {
    setState(() => _isLoading = true);
    try {
      final item = await _itemService.fetchItemById(widget.itemId);
      Profile? sellerProfile;
      if (item != null) {
        print('🟡 Testing ProfileService methods...');

        // Test both methods to identify which one works
        final test1 = await _profileService.getProfile(item.sellerId);
        print('🟡 getProfile() result: ${test1?.toJson()}');

        final test2 = await _profileService.fetchProfileById(item.sellerId);
        print('🟡 fetchProfileById() result: ${test2?.toJson()}');

        // Test direct Supabase query
        final directTest = await Supabase.instance.client
            .from('profiles')
            .select()
            .eq('id', item.sellerId)
            .maybeSingle();
        print('🟡 Direct query result: $directTest');

        // Use getProfile() as primary method since both are similar
        sellerProfile = await _profileService.getProfile(item.sellerId);

        if (sellerProfile == null) {
          print('❌ All profile fetch methods returned null');
        }
      }
      setState(() {
        _item = item;
        _sellerProfile = sellerProfile;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error in _loadItemAndSeller: $e');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load item or seller: $e')),
        );
      }
    }
  }

  Future<void> _startChat() async {
    final currentUser = Supabase.instance.client.auth.currentUser;

    // Debugging: Check authentication
    print('🟡 _startChat() called');
    print('🟡 Current user: ${currentUser?.id}');
    print('🟡 Item: ${_item?.id}');
    print('🟡 Seller: ${_item?.sellerId}');
    print('🟡 Seller profile: ${_sellerProfile?.toJson()}');

    if (currentUser == null) {
      print('❌ User not authenticated');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to message sellers')),
      );
      return;
    }

    if (_item == null || _sellerProfile == null) {
      print('❌ Cannot start chat: Item or seller profile is null');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot start chat: Item or seller information missing')),
      );
      return;
    }

    // Prevent messaging yourself
    if (currentUser.id == _item!.sellerId) {
      print('❌ Cannot message yourself');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You cannot message yourself')),
      );
      return;
    }

    setState(() => _isStartingChat = true);
    try {
      print('🟡 Calling ChatService.startChat...');
      final chat = await _chatService.startChat(_item!.id, _item!.sellerId);
      print('✅ Chat created successfully: ${chat.id}');

      if (mounted) {
        print('🟡 Navigating to ChatScreen...');
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              chat: chat,
              otherUser: _sellerProfile,
            ),
          ),
        );
        print('✅ Navigation completed');
      }
    } catch (e, stackTrace) {
      print('❌ Failed to start chat: $e');
      print('❌ Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start chat: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isStartingChat = false);
      }
    }
  }

  // ADD THIS METHOD: Purchase Item
  Future<void> _purchaseItem() async {
    final currentUser = Supabase.instance.client.auth.currentUser;

    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to purchase items')),
      );
      return;
    }

    if (_item == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Item information not available')),
      );
      return;
    }

    // Prevent buying your own items
    if (currentUser.id == _item!.sellerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You cannot purchase your own item')),
      );
      return;
    }

    // Check if item is available
    if (!_item!.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This item is no longer available')),
      );
      return;
    }

    setState(() => _isPurchasing = true);
    try {
      // Show confirmation dialog
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: const Text('Confirm Purchase', style: TextStyle(color: Colors.white)),
          content: Text(
            'Are you sure you want to purchase "${_item!.title}" for ₱${_item!.price.toStringAsFixed(2)}?',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),
              child: const Text('Confirm Purchase'),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        // Create the sale
        await _saleService.createSale(
          itemId: _item!.id,
          sellerId: _item!.sellerId,
          weightLbs: 1.0, // You might want to calculate this based on item category
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Purchase successful! Waiting for seller confirmation.')),
        );

        // Navigate to purchase history
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const PurchaseHistoryScreen(),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to purchase item: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPurchasing = false);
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
            colorScheme.primary.withOpacity(0.18),
            colorScheme.surface,
          ],
          center: const Alignment(0, -0.75),
          radius: 1.3,
        ),
      ),
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: colorScheme.primary),
            title: Text(
              _isLoading ? 'Loading...' : (_item?.title ?? ''),
              style: TextStyle(
                color: colorScheme.primary,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            centerTitle: true,
          ),
          body: _isLoading
              ? Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
            ),
          )
              : _item == null
              ? const Center(
            child: Text(
              'Item not found',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
          )
              : _buildItemDetail(colorScheme),
        ),
      ),
    );
  }

  Widget _buildItemDetail(ColorScheme colorScheme) {
    final String? currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final bool isSeller = currentUserId == _item!.sellerId;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image Gallery
          Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 700),
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.primary.withOpacity(0.3),
                    blurRadius: 44,
                    spreadRadius: 10,
                  )
                ],
                borderRadius: BorderRadius.circular(32),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: _item!.imageUrls.isNotEmpty
                    ? SizedBox(
                  height: 280,
                  child: PageView.builder(
                    itemCount: _item!.imageUrls.length,
                    onPageChanged: (index) {
                      setState(() => _currentImageIndex = index);
                    },
                    itemBuilder: (context, index) {
                      return Image.network(
                        _item!.imageUrls[index],
                        height: 280,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            height: 280,
                            color: colorScheme.surface,
                            child: Icon(
                              Icons.broken_image,
                              size: 72,
                              color: colorScheme.primary,
                            ),
                          );
                        },
                      );
                    },
                  ),
                )
                    : Container(
                  height: 280,
                  color: colorScheme.surface,
                  child: Icon(
                    Icons.image,
                    size: 72,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),

          // Image Indicator Dots
          if (_item!.imageUrls.length > 1)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _item!.imageUrls.length,
                      (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _currentImageIndex == index
                          ? colorScheme.primary
                          : Colors.white.withOpacity(0.3),
                    ),
                  ),
                ),
              ),
            ),

          const SizedBox(height: 20),

          // Title
          Text(
            _item!.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 30,
              color: colorScheme.onSurface,
            ),
          ),

          const SizedBox(height: 8),

          // Price
          Center(
            child: Text(
              '₱${_item!.price.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 32,
                color: colorScheme.primary,
                fontWeight: FontWeight.w900,
                shadows: [
                  Shadow(
                    blurRadius: 18,
                    color: colorScheme.primary,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Detail Rows
          _detailRow('Category', _item!.category, colorScheme),
          _detailRow('Condition', _item!.condition, colorScheme),
          _detailRow(
            'Listed',
            _formatDate(_item!.createdAt),
            colorScheme,
          ),
          _detailRow('Status', _item!.status.toUpperCase(), colorScheme),

          // Description
          if (_item!.description.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Description:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.surface.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: colorScheme.primary.withOpacity(0.2),
                      ),
                    ),
                    child: Text(
                      _item!.description,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.5,
                        color: colorScheme.onSurface.withOpacity(0.90),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 30),

          // Seller Profile Section
          if (_sellerProfile != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Seller',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: colorScheme.primary,
                      backgroundImage: _sellerProfile!.photoUrl != null
                          ? NetworkImage(_sellerProfile!.photoUrl!)
                          : null,
                      child: _sellerProfile!.photoUrl == null
                          ? Icon(Icons.person, color: Colors.white, size: 30)
                          : null,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _sellerProfile!.fullName ?? _sellerProfile!.email ?? 'Unknown User',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: Colors.white,
                            ),
                          ),
                          if (_sellerProfile!.bio != null && _sellerProfile!.bio!.trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text(
                                _sellerProfile!.bio!,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Seller',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning, color: Colors.orange, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Seller information not available',
                          style: TextStyle(
                            color: Colors.orange,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),

          // UPDATED: Only show Contact Seller button for buyers
          if (!isSeller && _sellerProfile != null)
            Column(
              children: [
                if (_item!.isAvailable)
                  SizedBox(
                    width: double.infinity, // Makes button full width
                    height: 50, // Fixed height
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _isStartingChat ? null : _startChat,
                      icon: _isStartingChat
                          ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(colorScheme.onPrimary),
                        ),
                      )
                          : const Icon(Icons.message, size: 20),
                      label: _isStartingChat
                          ? const Text('Starting Chat...')
                          : const Text('Contact Seller'),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        'This item is no longer available',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
              ],
            )
          else if (!isSeller && _sellerProfile == null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  'Cannot contact seller - profile unavailable',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 16,
                  ),
                ),
              ),
            ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, ColorScheme colorScheme) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(
            '$label:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: colorScheme.primary,
              fontSize: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 16,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    ); // This closing parenthesis was missing
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.month}/${date.day}/${date.year}';
    }
  }
}