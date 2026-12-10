import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const Color warnaUtama = Color(0xFF153354);
const Color warnaJudul = Color(0xFF153354);
const Color warnaBorder = Color(0xFF5F6B7A);
const Color warnaLatar = Color(0xFFF4F7FB);

TextStyle authStyle({
  double size = 12,
  FontWeight weight = FontWeight.w400,
  Color color = warnaJudul,
  double? height,
}) {
  return GoogleFonts.poppins(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
}

class KolomInput extends StatefulWidget {
  final String label;
  final String hint;
  final IconData ikon;
  final bool password;
  final TextEditingController controller;
  final TextInputType tipe;

  const KolomInput({
    super.key,
    required this.label,
    required this.hint,
    required this.ikon,
    required this.controller,
    this.password = false,
    this.tipe = TextInputType.text,
  });

  @override
  State<KolomInput> createState() => _KolomInputState();
}

class _KolomInputState extends State<KolomInput> {
  bool sembunyi = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: authStyle(size: 12, weight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.controller,
          keyboardType: widget.tipe,
          obscureText: widget.password && sembunyi,
          style: authStyle(size: 12),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: authStyle(size: 11.5, color: Colors.grey.shade600),
            filled: true,
            fillColor: Colors.white,
            prefixIcon: Icon(widget.ikon, size: 20, color: warnaUtama),
            suffixIcon: widget.password
                ? IconButton(
                    icon: Icon(
                      sembunyi
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                      color: warnaUtama,
                    ),
                    onPressed: () => setState(() => sembunyi = !sembunyi),
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: warnaBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: warnaUtama, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

// tombol biru tua lebar penuh
class TombolUtama extends StatelessWidget {
  final String teks;
  final VoidCallback onPressed;

  const TombolUtama({super.key, required this.teks, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: warnaUtama,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text(
          teks,
          style: authStyle(size: 14, weight: FontWeight.w500, color: Colors.white),
        ),
      ),
    );
  }
}

AppBar appBarKembali(BuildContext context, String judul) {
  return AppBar(
    backgroundColor: warnaLatar,
    surfaceTintColor: Colors.transparent,
    scrolledUnderElevation: 0,
    elevation: 0,
    titleSpacing: 0,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: warnaJudul),
      onPressed: () => Navigator.pop(context),
    ),
    title: Text(
      judul,
      style: authStyle(size: 22, weight: FontWeight.w600),
    ),
  );
}
