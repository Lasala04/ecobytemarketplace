import 'package:flutter/material.dart';
import '../services/favorite_service.dart';

class FavoriteButton extends StatefulWidget {
  final String itemId;
  final double size;
  final Color? color;
  final VoidCallback? onPressed;

  const FavoriteButton({
    Key? key,
    required this.itemId,
    this.size = 24,
    this.color,
    this.onPressed,
  }) : super(key: key);

  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton> {
  final FavoriteService _favoriteService = FavoriteService();
  bool _isFavorited = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkFavoriteStatus();
  }

  Future<void> _checkFavoriteStatus() async {
    try {
      final isFavorited = await _favoriteService.isItemFavorited(widget.itemId);
      if (mounted) {
        setState(() => _isFavorited = isFavorited);
      }
    } catch (e) {
      print('Error checking favorite status: $e');
    }
  }

  Future<void> _toggleFavorite() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    try {
      final newStatus = await _favoriteService.toggleFavorite(widget.itemId);
      if (mounted) {
        setState(() => _isFavorited = newStatus);
      }

      // Call optional callback
      widget.onPressed?.call();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update favorite: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final buttonColor = widget.color ?? colorScheme.primary;

    return IconButton(
      onPressed: _isLoading ? null : _toggleFavorite,
      icon: _isLoading
          ? SizedBox(
        width: widget.size,
        height: widget.size,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(buttonColor),
        ),
      )
          : Icon(
        _isFavorited ? Icons.favorite : Icons.favorite_border,
        color: _isFavorited ? Colors.red : buttonColor,
        size: widget.size,
      ),
      splashRadius: widget.size * 0.7,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints(
        minWidth: widget.size + 8,
        minHeight: widget.size + 8,
      ),
    );
  }
}