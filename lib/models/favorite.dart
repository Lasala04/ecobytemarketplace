class Favorite {
  final String id;
  final String userId;
  final String itemId;
  final DateTime createdAt;
  final Map<String, dynamic>? item;

  Favorite({
    required this.id,
    required this.userId,
    required this.itemId,
    required this.createdAt,
    this.item,
  });

  factory Favorite.fromJson(Map<String, dynamic> json) {
    return Favorite(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      itemId: json['item_id'] as String,
      createdAt: DateTime.parse(json['created_at']),
      item: json['items'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'item_id': itemId,
      'created_at': createdAt.toIso8601String(),
      'items': item,
    };
  }
}