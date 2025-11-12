// Update lib/screens/review_screen.dart
import 'package:flutter/material.dart';
import '../services/review_service.dart';
import '../services/chat_service.dart';
import '../services/sale_service.dart';
import '../services/item_service.dart';

class ReviewScreen extends StatefulWidget {
  final String saleId;
  final String sellerId;
  final String itemName;
  final String chatId; // ADD THIS

  const ReviewScreen({
    super.key,
    required this.saleId,
    required this.sellerId,
    required this.itemName,
    required this.chatId, // ADD THIS
  });

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final ReviewService _reviewService = ReviewService();
  final ChatService _chatService = ChatService();
  final SaleService _saleService = SaleService();
  final ItemService _itemService = ItemService();

  int _rating = 0;
  final TextEditingController _commentController = TextEditingController();
  bool _isSubmitting = false;
  bool _hasExistingReview = false;
  Map<String, dynamic>? _existingReview;

  @override
  void initState() {
    super.initState();
    _checkExistingReview();
  }

  Future<void> _checkExistingReview() async {
    try {
      final existingReview = await _reviewService.getReviewBySaleId(widget.saleId);
      if (existingReview != null) {
        setState(() {
          _hasExistingReview = true;
          _existingReview = existingReview;
          _rating = existingReview['rating'] as int;
          _commentController.text = existingReview['comment'] as String? ?? '';
        });
      }
    } catch (e) {
      // Handle error silently
    }
  }

  Future<void> _completeTransaction() async {
    final currentContext = context;

    if (_rating == 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(currentContext).showSnackBar(
        const SnackBar(content: Text('Please select a rating')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      // 1. Submit review
      if (_hasExistingReview && _existingReview != null) {
        await _reviewService.updateReview(
          reviewId: _existingReview!['id'] as String,
          rating: _rating,
          comment: _commentController.text.trim(),
        );
      } else {
        await _reviewService.addReview(
          saleId: widget.saleId,
          reviewedId: widget.sellerId,
          rating: _rating,
          comment: _commentController.text.trim(),
        );
      }

      // 2. Update sale status to completed
      await _saleService.updateSaleStatus(widget.saleId, 'completed');

      // 3. Mark item as sold
      final sale = await _saleService.getSaleById(widget.saleId);
      if (sale != null) {
        await _itemService.markItemAsSold(sale['item_id'] as String);
      }

      // 4. Archive the chat
      await _chatService.archiveChat(widget.chatId);

      if (!mounted) return;

      ScaffoldMessenger.of(currentContext).showSnackBar(
        const SnackBar(
          content: Text('Transaction completed successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Navigate back to messages screen
      Navigator.popUntil(currentContext, (route) => route.isFirst);

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(currentContext).showSnackBar(
        SnackBar(content: Text('Failed to complete transaction: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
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
          _hasExistingReview ? 'Edit Review' : 'Write Review',
          style: TextStyle(color: colorScheme.primary),
        ),
        iconTheme: IconThemeData(color: colorScheme.primary),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colorScheme.primary.withOpacity(0.1), // Acceptable for dynamic colors
                    colorScheme.secondary.withOpacity(0.05), // Acceptable for dynamic colors
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colorScheme.primary.withOpacity(0.2)), // Acceptable
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.star_rate_rounded,
                    size: 48,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _hasExistingReview ? 'Update Your Review' : 'How was your experience?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Item: ${widget.itemName}', // Fixed unnecessary braces
                    style: TextStyle(
                      color: colorScheme.onSurface.withOpacity(0.7), // Acceptable
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Rating Section
            Text(
              'Your Rating*',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return GestureDetector(
                    onTap: () => setState(() => _rating = index + 1),
                    child: Icon(
                      index < _rating ? Icons.star : Icons.star_border,
                      size: 48,
                      color: index < _rating ? Colors.amber : Colors.grey,
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                _rating == 0 ? 'Tap to rate' : '$_rating star${_rating > 1 ? 's' : ''}', // Fixed unnecessary braces
                style: TextStyle(
                  color: _rating == 0 ? Colors.grey : Colors.amber,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Comment Section
            Text(
              'Your Review',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: colorScheme.surface.withOpacity(0.7), // Acceptable
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colorScheme.primary.withOpacity(0.2)), // Acceptable
              ),
              child: TextField(
                controller: _commentController,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Share your experience with this seller...',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(16),
                ),
                style: const TextStyle(color: Colors.white),
              ),
            ),

            const SizedBox(height: 40),

            // Submit Button
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.primary.withOpacity(0.3), // Acceptable
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _completeTransaction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
                    : Text(
                  _hasExistingReview ? 'Update Review & Complete' : 'Submit Review & Complete',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            if (_hasExistingReview) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _isSubmitting
                    ? null
                    : () {
                  Navigator.pop(context);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.primary,
                  side: BorderSide(color: colorScheme.primary),
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text('Cancel'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}