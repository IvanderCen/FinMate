import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../utils/photo.dart';

/// Avatar bulat: foto profil bila ada, jika tidak huruf pertama nama.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.photoBase64,
    required this.name,
    required this.radius,
    this.initialStyle,
  });

  final String? photoBase64;
  final String name;
  final double radius;

  /// Gaya huruf inisial. Bila null dipakai Inter tebal.
  final TextStyle? initialStyle;

  String get _initial {
    final trimmed = name.trim();
    return trimmed.isNotEmpty ? trimmed[0].toUpperCase() : 'F';
  }

  @override
  Widget build(BuildContext context) {
    final bytes = decodePhoto(photoBase64);
    if (bytes != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFE8EEF6),
        backgroundImage: MemoryImage(bytes),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFF153354),
      child: Text(
        _initial,
        style:
            initialStyle ??
            GoogleFonts.inter(
              fontSize: radius * 0.85,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
      ),
    );
  }
}
