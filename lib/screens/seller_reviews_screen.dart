import 'package:flutter/material.dart';
import '../services/review_service.dart';
import '../widgets/rating_display.dart';

class SellerReviewsScreen extends StatefulWidget {
  final String sellerId;
  final String sellerName;

  const SellerReviewsScreen({
    super.key, // Fixed parameter
    required this.sellerId,
    required this.sellerName,
  });

  @override
  State<SellerReviewsScreen> createState() => _SellerReviewsScreenState();
}

class _SellerReviewsScreenState extends State<SellerReviewsScreen> {
  final ReviewService _reviewService = ReviewService();
  List<Map<String, dynamic>> _reviews = []; // Changed from Review to Map
  bool _isLoading = true;
  double _averageRating = 0.0;
  int _totalReviews = 0;

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    setState(() => _isLoading = true);
    try {
      final reviews = await _reviewService.fetchReviews(reviewedId: widget.sellerId);
      final stats = await _reviewService.getSellerRatingStats(reviewedId: widget.sellerId);

      setState(() {
        _reviews = reviews;
        _averageRating = stats['averageRating'];
        _totalReviews = stats['totalReviews'];
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load reviews: $e')),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  String _formatDate(String dateString) { // Changed parameter type
    final date = DateTime.parse(dateString);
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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Seller Reviews',
          style: TextStyle(color: colorScheme.primary),
        ),
        iconTheme: IconThemeData(color: colorScheme.primary),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadReviews,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // Rating Summary Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colorScheme.primary.withOpacity(0.1), // Acceptable for dynamic colors
                  colorScheme.secondary.withOpacity(0.05), // Acceptable for dynamic colors
                ],
              ),
            ),
            child: Column(
              children: [
                // Average Rating
                Text(
                  _averageRating.toStringAsFixed(1),
                  style: TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                // Stars
                RatingDisplay(
                  rating: _averageRating,
                  reviewCount: _totalReviews,
                  iconSize: 24,
                  alignment: MainAxisAlignment.center,
                ),
                const SizedBox(height: 8),
                // Review Count
                Text(
                  'Based on $_totalReviews review${_totalReviews != 1 ? 's' : ''}',
                  style: const TextStyle( // Fixed deprecated withOpacity
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.sellerName,
                  style: const TextStyle( // Fixed deprecated withOpacity
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Reviews List
          Expanded(
            child: _reviews.isEmpty
                ? _buildEmptyState(colorScheme)
                : RefreshIndicator(
              onRefresh: _loadReviews,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _reviews.length,
                itemBuilder: (context, index) {
                  return _buildReviewCard(_reviews[index], colorScheme);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.reviews_outlined,
            size: 64,
            color: Colors.white38,
          ),
          const SizedBox(height: 16),
          Text(
            'No reviews yet',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            'Reviews from buyers will appear here',
            style: TextStyle(color: Colors.white38, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(Map<String, dynamic> review, ColorScheme colorScheme) {
    final rating = review['rating'] as int;
    final comment = review['comment'] as String? ?? '';
    final createdAt = review['created_at'] as String;
    final reviewer = review['reviewer'] as Map<String, dynamic>? ?? {};
    final reviewerName = reviewer['full_name'] as String? ?? 'A buyer';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: colorScheme.surface.withOpacity(0.8), // Acceptable for dynamic colors
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with rating and date
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Stars
                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      index < rating ? Icons.star : Icons.star_border,
                      size: 16,
                      color: Colors.amber,
                    );
                  }),
                ),
                Text(
                  _formatDate(createdAt),
                  style: const TextStyle( // Fixed deprecated withOpacity
                    color: Colors.white60,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Review Comment
            if (comment.isNotEmpty)
              Text(
                comment,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            // Empty comment placeholder
            if (comment.isEmpty)
              Text(
                'No comment provided',
                style: const TextStyle( // Fixed deprecated withOpacity
                  color: Colors.white54,
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
            const SizedBox(height: 8),
            // Reviewer info
            Text(
              'From $reviewerName',
              style: const TextStyle( // Fixed deprecated withOpacity
                color: Colors.white60,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}