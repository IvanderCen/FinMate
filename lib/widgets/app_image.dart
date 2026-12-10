import 'package:flutter/material.dart';

class AppAssets {
  static const logo = 'assets/images/logos/main-logo.png';
  static const splashIllustration = 'assets/images/logos/logo-set.png';
}

class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.assetPath,
    required this.size,
    this.placeholderIcon = Icons.image_outlined,
  });

  final String assetPath;
  final double size;
  final IconData placeholderIcon;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0x1A153354),
        borderRadius: BorderRadius.circular(size * 0.2),
        border: Border.all(color: const Color(0x33153354)),
      ),
      child: Icon(
        placeholderIcon,
        size: size * 0.4,
        color: const Color(0x80153354),
      ),
    );
  }
}
