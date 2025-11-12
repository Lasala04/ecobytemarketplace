import 'package:supabase_flutter/supabase_flutter.dart';

class ReviewService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Submit a review for a seller after a transaction
  Future<void> submitReview({
    required String saleId,
    required String sellerId,
    required int rating,
    required String comment,
  }) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      throw Exception('User must be logged in to submit a review');
    }

    await _supabase.from('reviews').insert({
      'sale_id': saleId,
      'reviewer_id': currentUser.id,
      'reviewed_id': sellerId,
      'rating': rating,
      'comment': comment.isNotEmpty ? comment : null,
    });
  }

  /// Get review by sale ID for the current user
  Future<Map<String, dynamic>?> getReviewBySaleId(String saleId) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return null;

    final response = await _supabase
        .from('reviews')
        .select()
        .eq('sale_id', saleId)
        .eq('reviewer_id', currentUser.id)
        .maybeSingle();

    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }

  /// Add a new review
  Future<void> addReview({
    required String saleId,
    required String reviewedId,
    required int rating,
    required String comment,
  }) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      throw Exception('User must be logged in to submit a review');
    }

    await _supabase.from('reviews').insert({
      'sale_id': saleId,
      'reviewer_id': currentUser.id,
      'reviewed_id': reviewedId,
      'rating': rating,
      'comment': comment.isNotEmpty ? comment : null,
    });
  }

  /// Update an existing review
  Future<void> updateReview({
    required String reviewId,
    required int rating,
    required String comment,
  }) async {
    await _supabase.from('reviews').update({
      'rating': rating,
      'comment': comment.isNotEmpty ? comment : null,
      'created_at': DateTime.now().toIso8601String(),
    }).eq('id', reviewId);
  }

  /// Get seller rating statistics (average rating and total reviews)
  Future<Map<String, dynamic>> getSellerRatingStats({required String reviewedId}) async {
    final response = await _supabase
        .from('reviews')
        .select('rating')
        .eq('reviewed_id', reviewedId);

    // FIX: Proper type casting
    List<Map<String, dynamic>> data = [];
    if (response is List) {
      data = response.whereType<Map<String, dynamic>>().toList();
    }

    if (data.isEmpty) {
      return {
        'averageRating': 0.0,
        'totalReviews': 0,
      };
    }

    final totalRating = data.fold<double>(
      0,
          (sum, review) => sum + (review['rating'] as num).toDouble(),
    );

    final averageRating = totalRating / data.length;

    return {
      'averageRating': averageRating,
      'totalReviews': data.length,
    };
  }

  /// Get average rating for a seller
  Future<double> getSellerRating(String sellerId) async {
    final response = await _supabase
        .from('reviews')
        .select('rating')
        .eq('reviewed_id', sellerId);

    // FIX: Proper type casting
    List<Map<String, dynamic>> data = [];
    if (response is List) {
      data = response.whereType<Map<String, dynamic>>().toList();
    }

    if (data.isEmpty) return 0.0;

    final totalRating = data.fold<double>(
      0,
          (sum, review) => sum + (review['rating'] as num).toDouble(),
    );

    return totalRating / data.length;
  }

  /// Get reviews for a seller
  Future<List<Map<String, dynamic>>> getSellerReviews(String sellerId) async {
    final response = await _supabase
        .from('reviews')
        .select('''
          id,
          rating,
          comment,
          created_at,
          reviewer:reviewer_id (id, full_name, photo_url)
        ''')
        .eq('reviewed_id', sellerId)
        .order('created_at', ascending: false);

    // FIX: Proper type casting
    if (response is List) {
      return response.whereType<Map<String, dynamic>>().toList();
    }
    return [];
  }

  /// Fetch reviews for a specific seller
  Future<List<Map<String, dynamic>>> fetchReviews({required String reviewedId}) async {
    final response = await _supabase
        .from('reviews')
        .select('''
        id,
        rating,
        comment,
        created_at,
        reviewer:reviewer_id (id, full_name, photo_url)
      ''')
        .eq('reviewed_id', reviewedId)
        .order('created_at', ascending: false);

    // FIX: Proper type casting
    if (response is List) {
      return response.whereType<Map<String, dynamic>>().toList();
    }
    return [];
  }

  /// Check if user has already reviewed a sale
  Future<bool> hasSaleBeenReviewed(String saleId) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return false;

    final response = await _supabase
        .from('reviews')
        .select('id')
        .eq('sale_id', saleId)
        .eq('reviewer_id', currentUser.id)
        .maybeSingle();

    return response != null;
  }

  /// Check if user has already reviewed a sale (alias for hasSaleBeenReviewed)
  Future<bool> hasUserReviewedSale(String saleId) async {
    return hasSaleBeenReviewed(saleId);
  }
}