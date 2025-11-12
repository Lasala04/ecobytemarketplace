import 'package:flutter/material.dart';
import '../widgets/seller_badge.dart';

class ItemCard extends StatelessWidget {
  final String? itemId;
  final String title;
  final String description;
  final double price;
  final String? imageUrl;
  final int? ecoScore;
  final String? sellerName;
  final String? sellerRole;
  final VoidCallback onTap;

  const ItemCard({
    Key? key,
    this.itemId,
    required this.title,
    required this.description,
    required this.price,
    this.imageUrl,
    this.ecoScore,
    this.sellerName,
    this.sellerRole,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: colorScheme.surface.withOpacity(0.6), // FIXED: withOpacity
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.primary.withOpacity(0.2), // FIXED: withOpacity
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: colorScheme.primary.withOpacity(0.1), // FIXED: withOpacity
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              // Content Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left: Album-style Image with gradient overlay
                  _buildImageSection(colorScheme),

                  // Right: Item Details
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Item Name
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),

                          // Description
                          Text(
                            description,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white.withOpacity(0.65), // FIXED: withOpacity
                              height: 1.4,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 12),

                          // Bottom Row: Seller + Eco Score
                          Row(
                            children: [
                              // Seller Badge (if available)
                              if (sellerName != null && sellerRole != null)
                                Expanded(
                                  child: SellerBadge(
                                    badge: sellerRole!,
                                    name: sellerName!,
                                    role: sellerRole!,
                                    size: 22,
                                    fontSize: 11,
                                  ),
                                )
                              else
                                const Expanded(child: SizedBox()),

                              // Eco Score (if available)
                              if (ecoScore != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _getEcoColor(ecoScore!).withOpacity(0.2), // FIXED: withOpacity
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _getEcoColor(ecoScore!).withOpacity(0.5), // FIXED: withOpacity
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.eco,
                                        size: 14,
                                        color: _getEcoColor(ecoScore!),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$ecoScore',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: _getEcoColor(ecoScore!),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Price
                          Text(
                            '₱${price.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: colorScheme.primary,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Hover Glow Effect
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(16),
                    splashColor: colorScheme.primary.withOpacity(0.1), // FIXED: withOpacity
                    highlightColor: colorScheme.primary.withOpacity(0.05), // FIXED: withOpacity
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageSection(ColorScheme colorScheme) {
    return Container(
      width: 120,
      height: 140,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme.primary.withOpacity(0.3), // FIXED: withOpacity
            colorScheme.secondary.withOpacity(0.2), // FIXED: withOpacity
          ],
        ),
      ),
      child: Stack(
        children: [
          // Background Image
          if (imageUrl != null && imageUrl!.isNotEmpty)
            Image.network(
              imageUrl!,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
            )
          else
            _buildPlaceholder(),

          // Gradient Overlay (Spotify-style)
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.7), // FIXED: withOpacity
                ],
                stops: const [0.5, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: Colors.grey[900],
      child: Icon(
        Icons.laptop,
        size: 48,
        color: Colors.white.withOpacity(0.3), // FIXED: withOpacity
      ),
    );
  }

  Color _getEcoColor(int score) {
    if (score >= 80) return const Color(0xFF1DB954); // Spotify Green
    if (score >= 60) return const Color(0xFFFFD700); // Gold
    if (score >= 40) return const Color(0xFFFFA500); // Orange
    return const Color(0xFFFF4444); // Red
  }
}