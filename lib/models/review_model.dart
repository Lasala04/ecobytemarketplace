class Review {
  final String id;
  final String reviewerId;
  final String reviewedId;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final Map<String, dynamic>? reviewer; // ADD THIS

  Review({
    required this.id,
    required this.reviewerId,
    required this.reviewedId,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.reviewer, // ADD THIS
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
    id: json['id'] as String,
    reviewerId: json['reviewer_id'] as String,
    reviewedId: json['reviewed_id'] as String,
    rating: json['rating'] as int,
    comment: json['comment'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    reviewer: json['reviewers'] as Map<String, dynamic>?, // ADD THIS
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'reviewer_id': reviewerId,
    'reviewed_id': reviewedId,
    'rating': rating,
    'comment': comment,
    'created_at': createdAt.toIso8601String(),
    'reviewers': reviewer, // ADD THIS
  };
}