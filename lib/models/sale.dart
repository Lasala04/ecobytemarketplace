class Sale {
  final String id;
  final String sellerId;
  final String buyerId; // ADD THIS
  final String itemId;
  final double weightLbs;
  final String status;
  final DateTime soldAt;
  final DateTime createdAt; // ADD THIS

  Sale({
    required this.id,
    required this.sellerId,
    required this.buyerId, // ADD THIS
    required this.itemId,
    required this.weightLbs,
    required this.status,
    required this.soldAt,
    required this.createdAt, // ADD THIS
  });

  factory Sale.fromJson(Map<String, dynamic> json) {
    return Sale(
      id: json['id'] as String,
      sellerId: json['seller_id'] as String,
      buyerId: json['buyer_id'] as String, // ADD THIS
      itemId: json['item_id'] as String,
      weightLbs: (json['weight_lbs'] as num).toDouble(),
      status: json['status'] as String,
      soldAt: DateTime.parse(json['sold_at'] as String),
      createdAt: DateTime.parse(json['created_at'] as String), // ADD THIS
    );
  }

  // Add status constants
  static const String pending = 'pending';
  static const String completed = 'completed';
  static const String cancelled = 'cancelled';
}