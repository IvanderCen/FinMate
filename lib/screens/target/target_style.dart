import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const Color targetNavy = Color(0xFF153354);
const Color targetBlue = Color(0xFF4F8BFF);
const Color targetBackground = Color(0xFFF4F6FB);
const Color targetSky = Color(0xFF1E9FE0);
const Color targetGreen = Color(0xFF3CFF3C);

TextStyle targetPoppins({
  double size = 12,
  FontWeight weight = FontWeight.w400,
  Color color = targetNavy,
}) {
  return GoogleFonts.poppins(fontSize: size, fontWeight: weight, color: color);
}
