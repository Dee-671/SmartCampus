import 'dart:ui';
import 'package:flutter/material.dart';

class BlurredBackground extends StatelessWidget {
  final Widget child;
  final String assetPath;
  final double blur;
  final double opacityLight;
  final double opacityDark;

  const BlurredBackground({
    super.key,
    required this.child,
    this.assetPath = 'assets/campus_bg.png',
    this.blur = 15.0,
    this.opacityLight = 0.4,
    this.opacityDark = 0.2,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      children: [
        // Background Image with Blur
        Positioned.fill(
          child: Opacity(
            opacity: isDark ? opacityDark : opacityLight,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: Image.asset(
                assetPath,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  // Fallback if image is missing
                  return Container(color: isDark ? Colors.black : Colors.grey.shade100);
                },
              ),
            ),
          ),
        ),
        // The Actual Content
        child,
      ],
    );
  }
}
