import 'package:flutter/material.dart';

class RatingDisplay extends StatelessWidget {
  final double rating;
  final int reviewCount;
  final double iconSize;
  final bool showReviewCount;
  final MainAxisAlignment alignment;

  const RatingDisplay({
    Key? key,
    required this.rating,
    required this.reviewCount,
    this.iconSize = 16,
    this.showReviewCount = true,
    this.alignment = MainAxisAlignment.start,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Stars
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(5, (index) {
            return Icon(
              index < rating.floor() ? Icons.star : Icons.star_border,
              size: iconSize,
              color: Colors.amber,
            );
          }),
        ),
        const SizedBox(width: 4),
        // Rating text
        Text(
          rating.toStringAsFixed(1),
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: iconSize * 0.8,
          ),
        ),
        // Review count
        if (showReviewCount && reviewCount > 0) ...[
          const SizedBox(width: 4),
          Text(
            '($reviewCount)',
            style: TextStyle(
              color: Colors.white70,
              fontSize: iconSize * 0.7,
            ),
          ),
        ],
      ],
    );
  }
}