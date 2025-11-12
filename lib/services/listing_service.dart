import 'package:supabase_flutter/supabase_flutter.dart';

class ListingService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<void> createListing({
    required String title,
    required String description,
    required double price,
    required String status, // 'active' or 'sold'
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('You must be logged in!');
    final sellerId = user.id;

    final response = await _supabase.from('listings').insert({
      'seller_id': sellerId,
      'title': title,
      'description': description,
      'price': price,
      'status': status,
      'created_at': DateTime.now().toIso8601String(),
    });
    if (response.error != null) {
      throw Exception('Failed to create listing: \\${response.error!.message}');
    }
  }

  Future<List<dynamic>> fetchActiveListings() async {
    final response = await _supabase
        .from('listings')
        .select()
        .eq('status', 'active')
        .order('created_at', ascending: false);
    if (response.error != null) {
      throw Exception('Failed to fetch listings: \\${response.error!.message}');
    }
    return response.data as List<dynamic>;
  }

  Future<List<dynamic>> fetchMyListings({required String status}) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('Not logged in!');
    final response = await _supabase
        .from('listings')
        .select()
        .eq('seller_id', user.id)
        .eq('status', status)
        .order('created_at', ascending: false);
    if (response.error != null) {
      throw Exception('Failed to fetch my listings: \\${response.error!.message}');
    }
    return response.data as List<dynamic>;
  }

  Future<void> updateListing({
    required String listingId,
    String? title,
    String? description,
    double? price,
    String? status,
  }) async {
    final updateData = {
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (price != null) 'price': price,
      if (status != null) 'status': status,
      'updated_at': DateTime.now().toIso8601String(),
    };
    final response = await _supabase
        .from('listings')
        .update(updateData)
        .eq('id', listingId);
    if (response.error != null) {
      throw Exception('Failed to update listing: \\${response.error!.message}');
    }
  }

  Future<void> deleteListing(String listingId) async {
    final response = await _supabase
        .from('listings')
        .delete()
        .eq('id', listingId);
    if (response.error != null) {
      throw Exception('Failed to delete listing: \\${response.error!.message}');
    }
  }
}