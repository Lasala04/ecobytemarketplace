import 'package:supabase_flutter/supabase_flutter.dart';

class FavoriteService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Add item to favorites
  Future<void> addToFavorites(String itemId) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      throw Exception('User must be logged in to add favorites');
    }

    await _supabase.from('favorites').insert({
      'user_id': currentUser.id,
      'item_id': itemId,
    });
  }

  /// Remove item from favorites
  Future<void> removeFromFavorites(String itemId) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      throw Exception('User must be logged in to remove favorites');
    }

    await _supabase
        .from('favorites')
        .delete()
        .eq('user_id', currentUser.id)
        .eq('item_id', itemId);
  }

  /// Check if item is favorited by current user
  Future<bool> isItemFavorited(String itemId) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return false;

    final response = await _supabase
        .from('favorites')
        .select('id')
        .eq('user_id', currentUser.id)
        .eq('item_id', itemId)
        .maybeSingle();

    return response != null;
  }

  // In getUserFavorites method, fix the SQL query:
  Future<List<Map<String, dynamic>>> getUserFavorites() async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return [];

    final response = await _supabase
        .from('favorites')
        .select('''
        id,
        created_at,
        items:item_id (
          id,
          title,
          price,
          category,
          condition,
          description,
          image_urls,
          is_available,
          status,
          created_at,
          seller_id,
          profiles!items_seller_id_fkey (id, full_name, email, photo_url)  // FIXED: Use proper foreign key relationship
        )
      ''')
        .eq('user_id', currentUser.id)
        .order('created_at', ascending: false);

    return response as List<Map<String, dynamic>>;
  }

  /// Get favorite count for an item
  Future<int> getItemFavoriteCount(String itemId) async {
    final response = await _supabase
        .from('favorites')
        .select('id', const FetchOptions(count: CountOption.exact))
        .eq('item_id', itemId);

    return response.count;
  }

  /// Toggle favorite status (add if not favorited, remove if favorited)
  Future<bool> toggleFavorite(String itemId) async {
    final isFavorited = await isItemFavorited(itemId);

    if (isFavorited) {
      await removeFromFavorites(itemId);
      return false;
    } else {
      await addToFavorites(itemId);
      return true;
    }
  }

  /// Get recent favorites with pagination
  Future<List<Map<String, dynamic>>> getRecentFavorites({int limit = 20}) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return [];

    final response = await _supabase
        .from('favorites')
        .select('''
          id,
          created_at,
          items:item_id (
            id,
            title,
            price,
            category,
            condition,
            image_urls,
            is_available,
            seller_id
          )
        ''')
        .eq('user_id', currentUser.id)
        .order('created_at', ascending: false)
        .limit(limit);

    // FIX: Proper type casting
    return response as List<Map<String, dynamic>>;
  }
}