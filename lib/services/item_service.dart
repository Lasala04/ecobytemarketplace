import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/item.dart';

class ItemService {
  final SupabaseClient _supabase = Supabase.instance.client;
  SupabaseClient get supabase => _supabase;

  // Get current user ID
  String? get _userId => _supabase.auth.currentUser?.id;

  // Fetch all available items (for marketplace)
  Future<List<Item>> fetchAllItems() async {
    try {
      final response = await _supabase
          .from('items')
          .select()
          .eq('status', 'available')
          .order('created_at', ascending: false);

      // FIX: Handle the response properly
      if (response is List) {
        return response
            .whereType<Map<String, dynamic>>()
            .map((json) => Item.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch items: $e');
    }
  }

  // Fetch items by seller ID
  Future<List<Item>> fetchItemsBySeller(String sellerId) async {
    try {
      final response = await _supabase
          .from('items')
          .select()
          .eq('seller_id', sellerId)
          .order('created_at', ascending: false);

      // FIX: Handle the response properly
      if (response is List) {
        return response
            .whereType<Map<String, dynamic>>()
            .map((json) => Item.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch seller items: $e');
    }
  }

  // Fetch items by current user
  Future<List<Item>> fetchMyItems() async {
    if (_userId == null) throw Exception('User not authenticated');
    return fetchItemsBySeller(_userId!);
  }

  // Fetch single item by ID
  Future<Item?> fetchItemById(String itemId) async {
    try {
      final response = await _supabase
          .from('items')
          .select()
          .eq('id', itemId)
          .single();

      // FIX: Handle single item response
      if (response is Map<String, dynamic>) {
        return Item.fromJson(response);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to fetch item: $e');
    }
  }

  // ADD THIS: Mark item as sold (simplified version for purchase flow)
  Future<void> markItemAsSold(String itemId) async {
    try {
      await _supabase
          .from('items')
          .update({
        'is_available': false,
        'status': 'sold',
        'updated_at': DateTime.now().toIso8601String(),
      })
          .eq('id', itemId);
    } catch (e) {
      debugPrint('Error marking item as sold: $e');
      rethrow;
    }
  }

  // Mark item as sold (existing method - keep for compatibility)
  Future<Item> markAsSold(String itemId) async {
    try {
      final userId = _userId;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('items')
          .update({
        'status': 'sold',
        'updated_at': DateTime.now().toIso8601String(),
      })
          .eq('id', itemId)
          .eq('seller_id', userId)
          .select()
          .single();

      // FIX: Handle single item response
      if (response is Map<String, dynamic>) {
        return Item.fromJson(response);
      }
      throw Exception('Invalid response format');
    } catch (e) {
      throw Exception('Failed to mark item as sold: $e');
    }
  }

  // Update item status
  Future<Item> updateItemStatus(String itemId, String status) async {
    try {
      final userId = _userId;
      if (userId == null) throw Exception('User not authenticated');

      if (!ItemStatus.all.contains(status)) {
        throw Exception('Invalid status: $status');
      }

      final response = await _supabase
          .from('items')
          .update({
        'status': status,
        'updated_at': DateTime.now().toIso8601String(),
      })
          .eq('id', itemId)
          .eq('seller_id', userId)
          .select()
          .single();

      // FIX: Handle single item response
      if (response is Map<String, dynamic>) {
        return Item.fromJson(response);
      }
      throw Exception('Invalid response format');
    } catch (e) {
      throw Exception('Failed to update item status: $e');
    }
  }

  // Fetch items by status for current user
  Future<List<Item>> fetchMyItemsByStatus(String status) async {
    try {
      final userId = _userId;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('items')
          .select()
          .eq('seller_id', userId)
          .eq('status', status)
          .order('created_at', ascending: false);

      // FIX: Handle the response properly
      if (response is List) {
        return response
            .whereType<Map<String, dynamic>>()
            .map((json) => Item.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch items by status: $e');
    }
  }

  // Bulk update items status - MOST COMPATIBLE VERSION
  Future<void> bulkUpdateItemsStatus(List<String> itemIds, String status) async {
    try {
      final userId = _userId;
      if (userId == null) throw Exception('User not authenticated');

      if (!ItemStatus.all.contains(status)) {
        throw Exception('Invalid status: $status');
      }

      // Use a loop for maximum compatibility
      for (String itemId in itemIds) {
        await _supabase
            .from('items')
            .update({
          'status': status,
          'updated_at': DateTime.now().toIso8601String(),
        })
            .eq('id', itemId)
            .eq('seller_id', userId);
      }
    } catch (e) {
      throw Exception('Failed to bulk update items: $e');
    }
  }

  /// ---- IMAGE UPLOADS (always use Uint8List) ----

  // Upload image using bytes
  Future<String> uploadImage(Uint8List fileBytes, String fileName) async {
    try {
      final userId = _userId;
      if (userId == null) throw Exception('User not authenticated');
      final filePath = '$userId/${DateTime.now().millisecondsSinceEpoch}_$fileName';

      await _supabase.storage
          .from('item-images')
          .uploadBinary(filePath, fileBytes);

      final publicUrl = _supabase.storage
          .from('item-images')
          .getPublicUrl(filePath);

      return publicUrl;
    } catch (e) {
      throw Exception('Failed to upload image: $e');
    }
  }

  // Upload multiple images
  Future<List<String>> uploadImages(List<Uint8List> imagesBytes, List<String> fileNames) async {
    List<String> uploadedUrls = [];
    for (int i = 0; i < imagesBytes.length; i++) {
      final url = await uploadImage(imagesBytes[i], fileNames[i]);
      uploadedUrls.add(url);
    }
    return uploadedUrls;
  }

  // Update the createItem method to include location parameters
  Future<Item> createItem({
    required String title,
    required String description,
    required double price,
    required String category,
    required String condition,
    required List<Uint8List> imagesBytes,
    required List<String> fileNames,
    // ADD LOCATION PARAMETERS
    required double? latitude,
    required double? longitude,
    required String? meetupAddress,
  }) async {
    try {
      final userId = _userId;
      if (userId == null) throw Exception('User not authenticated');

      // Upload images first
      final imageUrls = await uploadImages(imagesBytes, fileNames);

      // Create item in database WITH LOCATION
      final response = await _supabase.from('items').insert({
        'seller_id': userId,
        'title': title,
        'description': description,
        'price': price,
        'category': category,
        'condition': condition,
        'image_urls': imageUrls,
        'status': 'available',
        // ADD LOCATION FIELDS
        'latitude': latitude,
        'longitude': longitude,
        'meetup_address': meetupAddress,
      }).select().single();

      // FIX: Handle single item response
      if (response is Map<String, dynamic>) {
        return Item.fromJson(response);
      }
      throw Exception('Invalid response format');
    } catch (e) {
      throw Exception('Failed to create item: $e');
    }
  }

  // Update item (optional, use Uint8List for new images)
  Future<Item> updateItem({
    required String itemId,
    String? title,
    String? description,
    double? price,
    String? category,
    String? condition,
    String? status,
    List<Uint8List>? newImagesBytes,
    List<String>? newFileNames,
  }) async {
    try {
      final userId = _userId;
      if (userId == null) throw Exception('User not authenticated');

      Map<String, dynamic> updates = {'updated_at': DateTime.now().toIso8601String()};

      if (title != null) updates['title'] = title;
      if (description != null) updates['description'] = description;
      if (price != null) updates['price'] = price;
      if (category != null) updates['category'] = category;
      if (condition != null) updates['condition'] = condition;
      if (status != null) updates['status'] = status;

      // Upload new images if provided
      if (newImagesBytes != null && newImagesBytes.isNotEmpty && newFileNames != null) {
        final imageUrls = await uploadImages(newImagesBytes, newFileNames);
        updates['image_urls'] = imageUrls;
      }

      final response = await _supabase
          .from('items')
          .update(updates)
          .eq('id', itemId)
          .eq('seller_id', userId)
          .select()
          .single();

      // FIX: Handle single item response
      if (response is Map<String, dynamic>) {
        return Item.fromJson(response);
      }
      throw Exception('Invalid response format');
    } catch (e) {
      throw Exception('Failed to update item: $e');
    }
  }

  // Delete item
  Future<void> deleteItem(String itemId) async {
    try {
      final userId = _userId;
      if (userId == null) throw Exception('User not authenticated');

      // 1. Fetch the item to get its image URLs
      final itemResponse = await _supabase
          .from('items')
          .select()
          .eq('id', itemId)
          .eq('seller_id', userId)
          .single();

      // FIX: Handle single item response
      if (itemResponse is! Map<String, dynamic>) {
        throw Exception('Item not found');
      }

      final imageUrls = (itemResponse['image_urls'] as List<dynamic>?) ?? [];

      // 2. Delete images from storage if any URLs exist
      for (final url in imageUrls) {
        if (url is String && url.isNotEmpty) {
          // Extract the relative storage path from the public URL
          final uri = Uri.parse(url);
          final segments = uri.pathSegments;
          // For a public URL like https://.../object/public/item-images/userid_filename.jpg,
          // the path after 'item-images/' is the storage path
          final idx = segments.indexOf('item-images');
          if (idx != -1 && idx + 1 < segments.length) {
            final storagePath = segments.sublist(idx + 1).join('/');
            await _supabase.storage
                .from('item-images')
                .remove([storagePath]);
          }
        }
      }

      // 3. Delete the item record
      await _supabase
          .from('items')
          .delete()
          .eq('id', itemId)
          .eq('seller_id', userId);
    } catch (e) {
      throw Exception('Failed to delete item: $e');
    }
  }

  // Search items by query
  Future<List<Item>> searchItems(String query) async {
    try {
      final response = await _supabase
          .from('items')
          .select()
          .eq('status', 'available')
          .ilike('title', '%$query%')
          .order('created_at', ascending: false);

      // FIX: Handle the response properly
      if (response is List) {
        return response
            .whereType<Map<String, dynamic>>()
            .map((json) => Item.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      throw Exception('Failed to search items: $e');
    }
  }

  // Filter items by category
  Future<List<Item>> filterByCategory(String category) async {
    try {
      final response = await _supabase
          .from('items')
          .select()
          .eq('status', 'available')
          .eq('category', category)
          .order('created_at', ascending: false);

      // FIX: Handle the response properly
      if (response is List) {
        return response
            .whereType<Map<String, dynamic>>()
            .map((json) => Item.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      throw Exception('Failed to filter items: $e');
    }
  }
}