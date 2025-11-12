import 'package:flutter/material.dart';

/// Utility to get badge title based on seller sales
String getSellerBadge(int sales) {
  if (sales >= 50) return "EcoLegend";
  if (sales >= 20) return "Aura Maxxer";
  if (sales >= 5) return "Eco Starter";
  return "New Seller";
}

/// Utility to get badge colors for your Spotify-style aura look
Color getBadgeColor(String badge) {
  switch (badge) {
    case "EcoLegend":
      return Colors.orangeAccent;
    case "Aura Maxxer":
      return Colors.blueAccent;
    case "Eco Starter":
      return Colors.greenAccent;
    default:
      return Colors.grey;
  }
}

/// Widget that shows a badge with aura-inspired glowing border and background
class SellerBadge extends StatelessWidget {
  final String badge;
  final String? name;  // ← Added optional name
  final String? role;  // ← Added optional role (not used but matches your call)
  final double? size;  // ← Added optional size (not used but matches your call)
  final double? fontSize; // ← Added optional fontSize (not used but matches your call)

  const SellerBadge({
    Key? key,
    required this.badge,
    this.name,
    this.role,
    this.size,
    this.fontSize,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final Color badgeColor = getBadgeColor(badge);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Seller name (if provided)
        if (name != null) ...[
          Icon(
            Icons.storefront,
            size: 12,
            color: Colors.white.withValues(alpha: 0.6),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              name!,
              style: TextStyle(
                fontSize: fontSize ?? 11,
                color: Colors.white.withValues(alpha: 0.7),
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
        ],

        // Badge
        Container(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.19),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: badgeColor, width: 1.3),
            boxShadow: [
              BoxShadow(
                color: badgeColor.withValues(alpha: 0.4),
                blurRadius: 10,
                spreadRadius: 1,
              )
            ],
          ),
          child: Text(
            badge,
            style: TextStyle(
              color: badgeColor,
              fontWeight: FontWeight.bold,
              fontSize: fontSize ?? 12,
              shadows: [
                Shadow(
                  blurRadius: 3,
                  color: badgeColor.withValues(alpha: 0.8),
                  offset: const Offset(0, 0),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}