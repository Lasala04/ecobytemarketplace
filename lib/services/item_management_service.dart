import 'package:supabase_flutter/supabase_flutter.dart';

class ItemManagementService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get items for current seller with pagination - FIXED VERSION
  Future<List<Map<String, dynamic>>> getSellerItems({
    String? status,
    int limit = 20,
    int offset = 0,
  }) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return [];

    try {
      // Build query based on whether status filter is provided
      dynamic response;
      if (status != null && status != 'all') {
        response = await _supabase
            .from('items')
            .select('''
            id,
            title,
            price,
            category,
            condition,
            image_urls,
            status,
            created_at,
            sold_at,
            favorites:favorites(count)
          ''')
            .eq('seller_id', currentUser.id)
            .eq('status', status)
            .order('created_at', ascending: false)
            .limit(limit)
            .range(offset, offset + limit - 1);
      } else {
        response = await _supabase
            .from('items')
            .select('''
            id,
            title,
            price,
            category,
            condition,
            image_urls,
            status,
            created_at,
            sold_at,
            favorites:favorites(count)
          ''')
            .eq('seller_id', currentUser.id)
            .order('created_at', ascending: false)
            .limit(limit)
            .range(offset, offset + limit - 1);
      }

      // Properly cast the response to List<Map<String, dynamic>>
      if (response is List) {
        return response.cast<Map<String, dynamic>>();
      } else {
        return [];
      }
    } catch (e) {
      print('Error fetching seller items: $e');
      return [];
    }
  }

  /// Mark item as sold
  Future<void> markAsSold(String itemId) async {
    await _supabase
        .from('items')
        .update({
      'status': 'sold',
      'sold_at': DateTime.now().toIso8601String(),
    })
        .eq('id', itemId);
  }

  /// Mark item as active (relist)
  Future<void> markAsActive(String itemId) async {
    await _supabase
        .from('items')
        .update({
      'status': 'active',
      'sold_at': null,
    })
        .eq('id', itemId);
  }

  /// Mark item as inactive (hide from listings)
  Future<void> markAsInactive(String itemId) async {
    await _supabase
        .from('items')
        .update({
      'status': 'inactive',
    })
        .eq('id', itemId);
  }

  /// Delete item permanently
  Future<void> deleteItem(String itemId) async {
    await _supabase
        .from('items')
        .delete()
        .eq('id', itemId);
  }

  /// Bulk update items status
  Future<void> bulkUpdateStatus(List<String> itemIds, String status) async {
    final Map<String, dynamic> updates = {
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
    };

    // Add status-specific fields
    if (status == 'sold') {
      updates['sold_at'] = DateTime.now().toIso8601String();
    } else if (status == 'active') {
      updates['sold_at'] = null;
    }

    await _supabase
        .from('items')
        .update(updates)
        .in_('id', itemIds);
  }

  /// Bulk delete items
  Future<void> bulkDeleteItems(List<String> itemIds) async {
    await _supabase
        .from('items')
        .delete()
        .in_('id', itemIds);
  }

  /// Get item statistics for seller
  Future<Map<String, dynamic>> getItemStats() async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return {};

    try {
      // Get counts by status with proper count option
      final response = await _supabase
          .from('items')
          .select('status', const FetchOptions(count: CountOption.exact))
          .eq('seller_id', currentUser.id);

      final counts = <String, int>{
        'active': 0,
        'sold': 0,
        'inactive': 0,
        'total': 0,
      };

      // Properly cast and count items by status
      if (response is List) {
        final items = response.cast<Map<String, dynamic>>();
        for (final item in items) {
          final status = item['status'] as String? ?? 'active';
          counts[status] = (counts[status] ?? 0) + 1;
          counts['total'] = counts['total']! + 1;
        }
      }

      return counts;
    } catch (e) {
      print('Error fetching item stats: $e');
      return {
        'active': 0,
        'sold': 0,
        'inactive': 0,
        'total': 0,
      };
    }
  }
}