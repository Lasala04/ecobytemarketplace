import 'package:flutter/material.dart';
import '../widgets/seller_badge.dart'; // If you want to show badges on home

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  final List<Map<String, String>> categories = const [
    {'title': 'Phones', 'emoji': '📱'},
    {'title': 'PCs', 'emoji': '💻'},
    {'title': 'Accessories', 'emoji': '🎧'},
    {'title': 'Components', 'emoji': '🔧'},
    {'title': 'Other', 'emoji': '📦'},
  ];

  final List<Map<String, String>> featured = const [
    {'name': 'iPhone 12 Pro', 'image': 'https://images.unsplash.com/photo-1611472173362-3f53dbd65d80?w=400'},
    {'name': 'Dell Laptop', 'image': 'https://images.unsplash.com/photo-1588872657578-7efd1f1555ed?w=400'},
    {'name': 'Sony Headphones', 'image': 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=400'},
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: [colorScheme.primary.withOpacity(0.19), colorScheme.background],
          center: const Alignment(-0.5, -0.7),
          radius: 1.4,
        ),
      ),
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            snap: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text(
              'EcoByte',
              style: textTheme.displayMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.3,
              ),
            ),
            actions: const [
              Icon(Icons.notifications_outlined, size: 26, color: Colors.greenAccent),
              SizedBox(width: 16),
              Icon(Icons.search, size: 26, color: Colors.greenAccent),
              SizedBox(width: 20),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Find, buy, and sell e-waste.',
                    style: textTheme.displayLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Aura farming, eco-maxxing style 🌱',
                    style: textTheme.bodyLarge?.copyWith(color: Colors.white60),
                  ),
                  const SizedBox(height: 32),
                  Text('Categories', style: TextStyle(color: colorScheme.primary, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 14),
                  _buildCategoryScroller(colorScheme),
                  const SizedBox(height: 40),
                  Text('Featured', style: TextStyle(color: colorScheme.primary, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildFeaturedScroller(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryScroller(ColorScheme colorScheme) {
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (context, _) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final cat = categories[index];
          return Container(
            width: 110,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                colors: [colorScheme.primary, Colors.greenAccent.shade400],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: colorScheme.primary.withOpacity(0.28),
                  blurRadius: 10,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(cat['emoji'] ?? '', style: const TextStyle(fontSize: 32)),
                  const SizedBox(height: 10),
                  Text(cat['title'] ?? '', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFeaturedScroller() {
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: featured.length,
        separatorBuilder: (context, _) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final item = featured[index];
          return Container(
            width: 170,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: Colors.greenAccent.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  Image.network(
                    item['image'] ?? '',
                    width: 170,
                    height: 150,
                    fit: BoxFit.cover,
                    color: Colors.black.withOpacity(0.38),
                    colorBlendMode: BlendMode.darken,
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      child: Text(
                        item['name'] ?? '',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 15,
                          shadows: [Shadow(blurRadius: 8, color: Colors.black)],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}