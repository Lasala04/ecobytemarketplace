class Item {
  final String id;
  final String sellerId;
  final String title;
  final String description;
  final double price;
  final String category;
  final String condition;
  final List<String> imageUrls;
  final String status; // 'available', 'sold', 'pending', 'draft'
  final DateTime createdAt;
  final DateTime updatedAt;
  // ADD THESE LOCATION FIELDS
  final double? latitude;
  final double? longitude;
  final String? meetupAddress;

  Item({
    required this.id,
    required this.sellerId,
    required this.title,
    required this.description,
    required this.price,
    required this.category,
    required this.condition,
    required this.imageUrls,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.latitude,
    this.longitude,
    this.meetupAddress,
  });

  // Add these getters for convenience
  bool get isAvailable => status == 'available';
  bool get isSold => status == 'sold';
  bool get isPending => status == 'pending';
  bool get isDraft => status == 'draft';

  factory Item.fromJson(Map<String, dynamic> json) {
    return Item(
      id: json['id'] as String,
      sellerId: json['seller_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      price: (json['price'] as num).toDouble(),
      category: json['category'] as String,
      condition: json['condition'] as String,
      imageUrls: (json['image_urls'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList() ?? [],
      status: json['status'] as String? ?? 'available',
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      // ADD LOCATION PARSING
      latitude: json['latitude'] != null ? (json['latitude'] as num).toDouble() : null,
      longitude: json['longitude'] != null ? (json['longitude'] as num).toDouble() : null,
      meetupAddress: json['meetup_address'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'seller_id': sellerId,
      'title': title,
      'description': description,
      'price': price,
      'category': category,
      'condition': condition,
      'image_urls': imageUrls,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      // ADD LOCATION TO JSON
      'latitude': latitude,
      'longitude': longitude,
      'meetup_address': meetupAddress,
    };
  }

  Item copyWith({
    String? id,
    String? sellerId,
    String? title,
    String? description,
    double? price,
    String? category,
    String? condition,
    List<String>? imageUrls,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    double? latitude,
    double? longitude,
    String? meetupAddress,
  }) {
    return Item(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      title: title ?? this.title,
      description: description ?? this.description,
      price: price ?? this.price,
      category: category ?? this.category,
      condition: condition ?? this.condition,
      imageUrls: imageUrls ?? this.imageUrls,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      meetupAddress: meetupAddress ?? this.meetupAddress,
    );
  }
}

// Add status constants
class ItemStatus {
  static const String available = 'available';
  static const String sold = 'sold';
  static const String pending = 'pending';
  static const String draft = 'draft';

  static const List<String> all = [available, sold, pending, draft];
}

// Categories & conditions constants
class ItemCategories {
  static const List<String> all = [
    'Electronics',
    'Computers',
    'Smartphones',
    'Tablets',
    'Accessories',
    'Gaming',
    'Other',
  ];
}

class ItemConditions {
  static const List<String> all = [
    'Brand New',
    'Like New',
    'Excellent',
    'Good',
    'Fair',
    'For Parts',
  ];
}