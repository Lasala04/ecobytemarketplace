class User {
  final String id;
  final String name;
  final int salesCount;
  final double rating; // 0.0 to 5.0
  final int numReviews;

  User({
    required this.id,
    required this.name,
    required this.salesCount,
    required this.rating,
    required this.numReviews,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      salesCount: json['sales_count'] as int? ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      numReviews: json['num_reviews'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'sales_count': salesCount,
      'rating': rating,
      'num_reviews': numReviews,
    };
  }

  User copyWith({
    String? id,
    String? name,
    int? salesCount,
    double? rating,
    int? numReviews,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      salesCount: salesCount ?? this.salesCount,
      rating: rating ?? this.rating,
      numReviews: numReviews ?? this.numReviews,
    );
  }
}