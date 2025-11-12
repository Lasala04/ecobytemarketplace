import 'package:supabase_flutter/supabase_flutter.dart';

class SaleService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Create a new sale - UPDATED FOR PURCHASE FLOW
  Future<void> createSale({
    required String itemId,
    required String sellerId,
    required double weightLbs,
  }) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      throw Exception('User must be logged in to create a sale');
    }

    await _supabase.from('sales').insert({
      'item_id': itemId,
      'seller_id': sellerId,
      'buyer_id': currentUser.id,
      'weight_lbs': weightLbs,
      'status': 'pending', // Start as pending, seller confirms later
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Get purchase history for current user (as buyer) with item and seller details
  Future<List<Map<String, dynamic>>> getPurchasesWithItems() async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return [];

    final response = await _supabase
        .from('sales')
        .select('''
        *,
        items:item_id (*),
        sellers:seller_id (id, full_name, email, photo_url)
      ''')
        .eq('buyer_id', currentUser.id)
        .order('created_at', ascending: false);

    // FIX: Proper type casting
    if (response is List) {
      return response.whereType<Map<String, dynamic>>().toList();
    }
    return [];
  }

  /// Get sales history for current user (as seller) with item and buyer details
  Future<List<Map<String, dynamic>>> getSalesWithItems() async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return [];

    final response = await _supabase
        .from('sales')
        .select('''
        *,
        items:item_id (*),
        buyers:buyer_id (id, full_name, email, photo_url)
      ''')
        .eq('seller_id', currentUser.id)
        .order('created_at', ascending: false);

    // FIX: Proper type casting
    if (response is List) {
      return response.whereType<Map<String, dynamic>>().toList();
    }
    return [];
  }

  /// Get total pounds reduced for landfill reduction stat
  Future<double> getTotalPoundsReduced(String userId) async {
    final response = await _supabase
        .from('sales')
        .select('weight_lbs')
        .eq('seller_id', userId)
        .eq('status', 'completed');

    // FIX: Proper type casting
    if (response is List) {
      final data = response.whereType<Map<String, dynamic>>().toList();
      if (data.isEmpty) return 0.0;

      double total = 0.0;
      for (final sale in data) {
        total += (sale['weight_lbs'] as num).toDouble();
      }
      return total;
    }
    return 0.0;
  }

  /// Update sale status (for sellers to confirm/cancel sales)
  Future<void> updateSaleStatus(String saleId, String status) async {
    await _supabase
        .from('sales')
        .update({
      'status': status,
      'sold_at': status == 'completed' ? DateTime.now().toIso8601String() : null
    })
        .eq('id', saleId);
  }

  /// Get sale by ID
  Future<Map<String, dynamic>?> getSaleById(String saleId) async {
    final response = await _supabase
        .from('sales')
        .select()
        .eq('id', saleId)
        .maybeSingle();

    if (response is Map<String, dynamic>) {
      return response;
    }
    return null;
  }

  /// Get sales by item ID
  Future<List<Map<String, dynamic>>> getSalesByItemId(String itemId) async {
    final response = await _supabase
        .from('sales')
        .select()
        .eq('item_id', itemId)
        .order('created_at', ascending: false);

    // FIX: Proper type casting
    if (response is List) {
      return response.whereType<Map<String, dynamic>>().toList();
    }
    return [];
  }

  /// Cancel a sale (for buyers)
  Future<void> cancelSale(String saleId) async {
    await _supabase
        .from('sales')
        .update({
      'status': 'cancelled',
      'sold_at': null,
    })
        .eq('id', saleId);
  }

  /// Get sales statistics for a seller
  Future<Map<String, dynamic>> getSellerStats(String sellerId) async {
    // Get total sales count - FIXED COUNT SYNTAX
    final salesCountResponse = await _supabase
        .from('sales')
        .select()
        .eq('seller_id', sellerId)
        .eq('status', 'completed');

    // FIX: Proper type casting
    List<Map<String, dynamic>> salesData = [];
    if (salesCountResponse is List) {
      salesData = salesCountResponse.whereType<Map<String, dynamic>>().toList();
    }

    // Get total revenue
    final revenueResponse = await _supabase
        .from('sales')
        .select('''
          items:item_id(price)
        ''')
        .eq('seller_id', sellerId)
        .eq('status', 'completed');

    // FIX: Proper type casting
    List<Map<String, dynamic>> revenueData = [];
    if (revenueResponse is List) {
      revenueData = revenueResponse.whereType<Map<String, dynamic>>().toList();
    }

    double totalRevenue = 0.0;
    for (final sale in revenueData) {
      final item = sale['items'] as Map<String, dynamic>?;
      if (item != null && item['price'] != null) {
        totalRevenue += (item['price'] as num).toDouble();
      }
    }

    // Get total pounds reduced
    final poundsReduced = await getTotalPoundsReduced(sellerId);

    return {
      'totalSales': salesData.length,
      'totalRevenue': totalRevenue,
      'poundsReduced': poundsReduced,
    };
  }

  /// Check if user has purchased an item
  Future<bool> hasUserPurchasedItem(String itemId) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return false;

    final response = await _supabase
        .from('sales')
        .select('id')
        .eq('item_id', itemId)
        .eq('buyer_id', currentUser.id)
        .eq('status', 'completed')
        .maybeSingle();

    return response != null;
  }

  /// Check if item has any active sales (for purchase flow)
  Future<bool> hasActiveSaleForItem(String itemId) async {
    final response = await _supabase
        .from('sales')
        .select('id')
        .eq('item_id', itemId)
        .in_('status', ['pending', 'completed'])
        .maybeSingle();

    return response != null;
  }

  /// Get pending sales count for seller - FIXED COUNT SYNTAX
  Future<int> getPendingSalesCount(String sellerId) async {
    final response = await _supabase
        .from('sales')
        .select()
        .eq('seller_id', sellerId)
        .eq('status', 'pending');

    // FIX: Proper type casting
    List<Map<String, dynamic>> data = [];
    if (response is List) {
      data = response.whereType<Map<String, dynamic>>().toList();
    }
    return data.length;
  }

  /// Alternative method to get count with proper syntax if needed
  Future<int> getSalesCount(String sellerId, {String? status}) async {
    var query = _supabase
        .from('sales')
        .select()
        .eq('seller_id', sellerId);

    if (status != null) {
      query = query.eq('status', status);
    }
    final response = await query;

    // FIX: Proper type casting
    List<Map<String, dynamic>> data = [];
    if (response is List) {
      data = response.whereType<Map<String, dynamic>>().toList();
    }
    return data.length;
  }

  // Add this method to lib/services/sale_service.dart
  Future<void> completeSale(String saleId) async {
    await _supabase
        .from('sales')
        .update({
      'status': 'completed',
      'sold_at': DateTime.now().toIso8601String(),
    })
        .eq('id', saleId);
  }

  /// Get sales for a specific item
  Future<List<Map<String, dynamic>>> getSalesForItem(String itemId) async {
    final response = await _supabase
        .from('sales')
        .select('''
          *,
          buyers:buyer_id (id, full_name, email, photo_url),
          sellers:seller_id (id, full_name, email, photo_url)
        ''')
        .eq('item_id', itemId)
        .order('created_at', ascending: false);

    // FIX: Proper type casting
    if (response is List) {
      return response.whereType<Map<String, dynamic>>().toList();
    }
    return [];
  }
}