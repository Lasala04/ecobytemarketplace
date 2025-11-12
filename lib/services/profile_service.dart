import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile.dart';

class ProfileService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetch a profile by user ID with real-time stats
  Future<Profile?> getProfile(String userId) async {
    try {
      print('🟡 getProfile() called for user: $userId');

      // Get basic profile data
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      print('🟡 getProfile() raw response: $response');

      if (response == null) {
        print('❌ getProfile(): No profile found for user: $userId');
        return null;
      }

      // Calculate real-time stats
      final stats = await _calculateUserStats(userId);

      // Combine profile data with calculated stats - FIXED: Cast to proper type
      final profileWithStats = {
        ...(response as Map<String, dynamic>),
        ...stats,
      };

      final profile = Profile.fromJson(profileWithStats);
      print('✅ getProfile() successfully parsed with stats: ${profile.toJson()}');
      return profile;
    } catch (e, stackTrace) {
      print('❌ Error in getProfile(): $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  /// Calculate real-time user statistics
  Future<Map<String, dynamic>> _calculateUserStats(String userId) async {
    try {
      // Get user's role
      final profileResponse = await _supabase
          .from('profiles')
          .select('role')
          .eq('id', userId)
          .single();

      final isSeller = (profileResponse as Map<String, dynamic>)['role'] == 'seller';

      if (isSeller) {
        return await _calculateSellerStats(userId);
      } else {
        return await _calculateBuyerStats(userId);
      }
    } catch (e) {
      print('Error calculating user stats: $e');
      return {
        'items_sold': 0,
        'average_rating': 0.0,
        'pounds_reduced': 0.0,
        'items_listed': 0,
      };
    }
  }

  /// Calculate stats for sellers
  Future<Map<String, dynamic>> _calculateSellerStats(String sellerId) async {
    try {
      // Get completed sales
      final salesResponse = await _supabase
          .from('sales')
          .select('''
            id,
            items:items(
              id,
              weight
            ),
            reviews:reviews(rating)
          ''')
          .eq('seller_id', sellerId)
          .eq('status', 'completed');

      // Calculate items sold
      final itemsSold = (salesResponse as List).length;

      // Calculate average rating from reviews
      double totalRating = 0.0;
      int reviewCount = 0;

      for (final sale in salesResponse) {
        final saleData = sale as Map<String, dynamic>;
        final reviews = saleData['reviews'] as List?;
        if (reviews != null && reviews.isNotEmpty) {
          for (final review in reviews) {
            final reviewData = review as Map<String, dynamic>;
            final rating = reviewData['rating'] as double?;
            if (rating != null) {
              totalRating += rating;
              reviewCount++;
            }
          }
        }
      }

      final averageRating = reviewCount > 0 ? totalRating / reviewCount : 0.0;

      // Calculate pounds reduced from sold items
      double poundsReduced = 0.0;
      for (final sale in salesResponse) {
        final saleData = sale as Map<String, dynamic>;
        final items = saleData['items'] as Map<String, dynamic>?;
        final weight = items?['weight'] as double?;
        if (weight != null) {
          poundsReduced += weight;
        }
      }

      // Get items listed count - FIXED: Use proper count method
      final itemsListedResponse = await _supabase
          .from('items')
          .select()
          .eq('seller_id', sellerId);

      final itemsListed = (itemsListedResponse as List).length;

      return {
        'items_sold': itemsSold,
        'average_rating': averageRating,
        'pounds_reduced': poundsReduced,
        'items_listed': itemsListed,
      };
    } catch (e) {
      print('Error calculating seller stats: $e');
      return {
        'items_sold': 0,
        'average_rating': 0.0,
        'pounds_reduced': 0.0,
        'items_listed': 0,
      };
    }
  }

  /// Calculate stats for buyers
  Future<Map<String, dynamic>> _calculateBuyerStats(String buyerId) async {
    try {
      // Get purchases count - FIXED: Use proper count method
      final purchasesResponse = await _supabase
          .from('sales')
          .select()
          .eq('buyer_id', buyerId)
          .eq('status', 'completed');

      final itemsBought = (purchasesResponse as List).length;

      // Get favorites count - FIXED: Use proper count method
      final favoritesResponse = await _supabase
          .from('favorites')
          .select()
          .eq('user_id', buyerId);

      final favoritesCount = (favoritesResponse as List).length;

      return {
        'items_sold': itemsBought, // For buyers, this represents items bought
        'average_rating': 0.0, // Buyers don't have ratings
        'pounds_reduced': 0.0, // Buyers don't reduce pounds directly
        'items_listed': favoritesCount, // Reuse this field for favorites count
      };
    } catch (e) {
      print('Error calculating buyer stats: $e');
      return {
        'items_sold': 0,
        'average_rating': 0.0,
        'pounds_reduced': 0.0,
        'items_listed': 0,
      };
    }
  }

  /// Stream for real-time profile updates with stats
  Stream<Profile> getProfileStream(String userId) {
    return _supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('id', userId)
        .asyncMap((data) async {
      if (data.isEmpty) throw Exception('Profile not found');
      return await getProfile(userId) ??
          Profile(id: userId, role: 'buyer', createdAt: DateTime.now());
    });
  }

  /// Fetch current user's profile with stats
  Future<Profile?> getCurrentUserProfile() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      print('❌ getCurrentUserProfile(): No authenticated user');
      return null;
    }
    return await getProfile(user.id);
  }

  /// Create a new profile (usually on signup)
  Future<void> createProfile({
    required String userId,
    required String email,
    required String role,
    String? fullName,
    String? bio,
    String? photoUrl,
    DateTime? birthday,
  }) async {
    try {
      print('🟡 Creating profile for user: $userId');

      await _supabase.from('profiles').insert({
        'id': userId,
        'email': email,
        'role': role,
        'full_name': fullName,
        'bio': bio,
        'photo_url': photoUrl,
        'birthday': birthday?.toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
      });

      print('✅ Profile created successfully for user: $userId');
    } catch (e, stackTrace) {
      print('❌ Error creating profile: $e');
      print('❌ Stack trace: $stackTrace');
      throw Exception('Failed to create profile: $e');
    }
  }

  /// Alternative method to fetch profile by ID (for backward compatibility)
  Future<Profile?> fetchProfileById(String userId) async {
    print('🟡 fetchProfileById() called - delegating to getProfile()');
    return await getProfile(userId);
  }

  /// Update profile information
  Future<void> updateProfile({
    required String userId,
    String? email,
    String? role,
    String? bio,
    String? photoUrl,
    String? fullName,
    DateTime? birthday,
  }) async {
    try {
      final updates = <String, dynamic>{
        if (email != null) 'email': email,
        if (role != null) 'role': role,
        if (bio != null) 'bio': bio,
        if (photoUrl != null) 'photo_url': photoUrl,
        if (fullName != null) 'full_name': fullName,
        if (birthday != null) 'birthday': birthday.toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      await _supabase
          .from('profiles')
          .update(updates)
          .eq('id', userId);

      print('✅ Profile updated successfully for user: $userId');
    } catch (e, stackTrace) {
      print('❌ Error updating profile: $e');
      print('❌ Stack trace: $stackTrace');
      throw Exception('Failed to update profile: $e');
    }
  }

  /// Test method to check if profile exists
  Future<bool> profileExists(String userId) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select('id')
          .eq('id', userId)
          .maybeSingle();

      return response != null;
    } catch (e) {
      print('Error checking profile existence: $e');
      return false;
    }
  }
}