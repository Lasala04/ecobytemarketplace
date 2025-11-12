import 'package:flutter/material.dart';

class GlowingLoader extends StatefulWidget {
  const GlowingLoader({Key? key}) : super(key: key);

  @override
  State<GlowingLoader> createState() => _GlowingLoaderState();
}

class _GlowingLoaderState extends State<GlowingLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Color?> _colorTween;

  @override
  void initState() {
    super.initState();
    _controller =
    AnimationController(duration: const Duration(seconds: 1), vsync: this)
      ..repeat(reverse: true);

    final colorScheme = Theme.of(context).colorScheme;
    _colorTween = ColorTween(
      begin: colorScheme.primary.withOpacity(0.5),
      end: colorScheme.primary,
    ).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Container(
        height: 64,
        width: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: _colorTween.value ?? colorScheme.primary,
              blurRadius: 24,
              spreadRadius: 7,
            ),
          ],
        ),
        child: CircularProgressIndicator(
          strokeWidth: 4,
          color: colorScheme.primary,
        ),
      ),
    );
  }
}