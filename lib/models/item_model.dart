import 'user_model.dart';

class Item {
  final String id;
  final String name;
  final String category;
  final String condition;
  final String brand;
  final String year;
  final String specs;
  final String price;
  final String description;
  final String imageUrl;
  final User seller;
  final double ecoScore; // 0.0-1.0 (percent/normalized)

  Item({
    required this.id,
    required this.name,
    required this.category,
    required this.condition,
    required this.brand,
    required this.year,
    required this.specs,
    required this.price,
    required this.description,
    required this.imageUrl,
    required this.seller,
    required this.ecoScore, // Add this required field
  });
}