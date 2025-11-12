import 'package:supabase_flutter/supabase_flutter.dart';

class TransactionService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Create new transaction
  Future<String> createTransaction({
    required String itemId,
    required String sellerId,
  }) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      throw Exception('User must be logged in');
    }

    // Get item details including meetup location
    final itemResponse = await _supabase
        .from('items')
        .select('meetup_location, seller_id')
        .eq('id', itemId)
        .single();

    final response = await _supabase
        .from('transactions')
        .insert({
      'item_id': itemId,
      'buyer_id': currentUser.id,
      'seller_id': sellerId,
      'meetup_location': itemResponse['meetup_location'],
      'status': 'pending',
    })
        .select('id')
        .single();

    return response['id'] as String;
  }

  // Complete transaction
  Future<void> completeTransaction(String transactionId) async {
    await _supabase
        .from('transactions')
        .update({
      'status': 'completed',
      'updated_at': DateTime.now().toIso8601String(),
    })
        .eq('id', transactionId);
  }

  // Cancel transaction
  Future<void> cancelTransaction(String transactionId) async {
    await _supabase
        .from('transactions')
        .update({
      'status': 'cancelled',
      'updated_at': DateTime.now().toIso8601String(),
    })
        .eq('id', transactionId);
  }

  // Archive chat
  Future<void> archiveChat(String conversationId) async {
    await _supabase
        .from('conversations')
        .update({'is_archived': true})
        .eq('id', conversationId);
  }
}