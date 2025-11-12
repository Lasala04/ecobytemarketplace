import 'package:flutter/material.dart';

class SellerRatingStars extends StatelessWidget {
  final double rating; // 0.0 to 5.0
  final int numReviews;
  final double size;

  const SellerRatingStars({Key? key, required this.rating, required this.numReviews, this.size = 16}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final starColor = Colors.amber;
    List<Widget> stars = List.generate(5, (index) {
      if (index < rating.floor()) {
        return Icon(Icons.star, size: size, color: starColor);
      } else if ((index + 0.5) < rating) {
        return Icon(Icons.star_half, size: size, color: starColor);
      } else {
        return Icon(Icons.star_border, size: size, color: starColor);
      }
    });

    return Row(
      children: [
        ...stars,
        SizedBox(width: 4),
        Text(
          '($numReviews)',
          style: TextStyle(
            color: Colors.white70,
            fontSize: size * 0.75,
          ),
        ),
      ],
    );
  }
}