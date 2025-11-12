import 'package:flutter/material.dart';
import '../services/sale_service.dart';
import '../services/review_service.dart';
import 'review_screen.dart';

class PurchaseHistoryScreen extends StatefulWidget {
  const PurchaseHistoryScreen({super.key});

  @override
  State<PurchaseHistoryScreen> createState() => _PurchaseHistoryScreenState();
}

class _PurchaseHistoryScreenState extends State<PurchaseHistoryScreen> {
  final SaleService _saleService = SaleService();
  final ReviewService _reviewService = ReviewService();
  List<Map<String, dynamic>> _purchases = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPurchaseHistory();
  }

  Future<void> _loadPurchaseHistory() async {
    setState(() => _isLoading = true);
    try {
      final purchases = await _saleService.getPurchasesWithItems();
      setState(() {
        _purchases = purchases;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load purchase history: $e')),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  void _navigateToReviewScreen(Map<String, dynamic> purchase, Map<String, dynamic> item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReviewScreen(
          saleId: purchase['id'],
          sellerId: purchase['seller_id'],
          itemName: item['title'] ?? 'Item',
          chatId: purchase['chat_id'] ?? '', // Add this - adjust field name as needed
        ),
      ),
    ).then((refresh) {
      if (refresh == true) {
        _loadPurchaseHistory();
      }
    });
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'completed':
        return 'Completed';
      case 'pending':
        return 'Pending';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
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
        title: Text(
          'Purchase History',
          style: TextStyle(color: colorScheme.primary),
        ),
        iconTheme: IconThemeData(color: colorScheme.primary),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPurchaseHistory,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _purchases.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_bag_outlined,
              size: 64,
              color: Colors.white38,
            ),
            SizedBox(height: 16),
            Text(
              'No purchases yet',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            SizedBox(height: 8),
            Text(
              'Your purchased items will appear here',
              style: TextStyle(color: Colors.white38, fontSize: 14),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadPurchaseHistory,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _purchases.length,
          itemBuilder: (context, index) {
            final purchase = _purchases[index];
            final item = purchase['items'] as Map<String, dynamic>? ?? {};
            final seller = purchase['sellers'] as Map<String, dynamic>? ?? {};

            return _buildPurchaseCard(purchase, item, seller, colorScheme);
          },
        ),
      ),
    );
  }

  Widget _buildPurchaseCard(
      Map<String, dynamic> purchase,
      Map<String, dynamic> item,
      Map<String, dynamic> seller,
      ColorScheme colorScheme) {
    final purchaseDate = purchase['sold_at'] != null
        ? DateTime.parse(purchase['sold_at'])
        : DateTime.parse(purchase['created_at']);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: colorScheme.surface.withValues(
        alpha: 0.8,
        colorSpace: colorScheme.surface.colorSpace,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Item Image
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    image: (item['image_urls'] as List?)?.isNotEmpty == true
                        ? DecorationImage(
                      image: NetworkImage((item['image_urls'] as List).first),
                      fit: BoxFit.cover,
                    )
                        : null,
                    color: colorScheme.primary.withValues(
                      alpha: 0.1,
                      colorSpace: colorScheme.primary.colorSpace,
                    ),
                  ),
                  child: (item['image_urls'] as List?)?.isEmpty ?? true
                      ? Icon(Icons.image, color: colorScheme.primary)
                      : null,
                ),
                const SizedBox(width: 12),
                // Item Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['title'] ?? 'Unknown Item',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₱${(item['price'] ?? 0).toStringAsFixed(2)}',
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Seller: ${seller['full_name'] ?? seller['email'] ?? 'Unknown'}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getStatusColor(purchase['status']).withValues(
                      alpha: 0.2,
                      colorSpace: _getStatusColor(purchase['status']).colorSpace,
                    ),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: _getStatusColor(purchase['status'])),
                  ),
                  child: Text(
                    _getStatusText(purchase['status']),
                    style: TextStyle(
                      color: _getStatusColor(purchase['status']),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Purchase Details
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weight: ${purchase['weight_lbs']} lbs',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    if (purchase['status'] == 'pending')
                      Text(
                        'Waiting for seller confirmation',
                        style: TextStyle(
                          color: Colors.orange,
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                  ],
                ),
                Text(
                  _formatDate(purchaseDate),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            // Additional info for completed purchases
            if (purchase['status'] == 'completed')
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Purchase completed',
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${purchase['weight_lbs']} lbs diverted from landfill!',
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Review Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _navigateToReviewScreen(purchase, item),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue,
                          side: const BorderSide(color: Colors.blue),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        icon: const Icon(Icons.star, size: 16),
                        label: FutureBuilder<bool>(
                          future: _reviewService.hasSaleBeenReviewed(purchase['id']),
                          builder: (context, snapshot) {
                            final hasReviewed = snapshot.data ?? false;
                            return Text(
                              hasReviewed ? 'Edit Review' : 'Write Review',
                              style: const TextStyle(fontSize: 12),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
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