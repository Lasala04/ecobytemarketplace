class Profile {
  final String id;
  final String? email;
  final String? photoUrl;
  final String? bio;
  final String role;
  final String? fullName;
  final DateTime? birthday;
  final DateTime createdAt;

  // NEW: Real-time stats fields
  final int itemsSold;
  final double averageRating;
  final double poundsReduced;
  final int itemsListed; // Keep for reference, but we'll focus on itemsSold

  Profile({
    required this.id,
    this.email,
    this.photoUrl,
    this.bio,
    required this.role,
    this.fullName,
    this.birthday,
    required this.createdAt,
    // Initialize new stats fields
    this.itemsSold = 0,
    this.averageRating = 0.0,
    this.poundsReduced = 0.0,
    this.itemsListed = 0,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      email: json['email'] as String?,
      photoUrl: json['photo_url'] as String?,
      bio: json['bio'] as String?,
      role: json['role'] as String,
      fullName: json['full_name'] as String?,
      birthday: json['birthday'] != null
          ? DateTime.parse(json['birthday'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      // Parse new stats fields
      itemsSold: (json['items_sold'] ?? 0) as int,
      averageRating: (json['average_rating'] ?? 0.0).toDouble(),
      poundsReduced: (json['pounds_reduced'] ?? 0.0).toDouble(),
      itemsListed: (json['items_listed'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'photo_url': photoUrl,
      'bio': bio,
      'role': role,
      'full_name': fullName,
      'birthday': birthday?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      // Include new stats fields
      'items_sold': itemsSold,
      'average_rating': averageRating,
      'pounds_reduced': poundsReduced,
      'items_listed': itemsListed,
    };
  }
}