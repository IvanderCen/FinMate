import 'package:flutter/material.dart';

const Color warnaUtama = Color(0xFF2B2D52);
const Color warnaJudul = Color(0xFF1E2A4A);
const Color warnaBorder = Color(0xFF9E7F85);

// kolom input (bisa dipakai untuk email, nama, password)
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
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: widget.controller,
          keyboardType: widget.tipe,
          obscureText: widget.password && sembunyi,
          style: const TextStyle(fontSize: 12),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: const TextStyle(fontSize: 11, color: Colors.grey),
            prefixIcon: Icon(widget.ikon, size: 18, color: warnaUtama),
            suffixIcon: widget.password
                ? IconButton(
                    icon: Icon(
                      sembunyi ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 18,
                      color: warnaUtama,
                    ),
                    onPressed: () {
                      setState(() {
                        sembunyi = !sembunyi;
                      });
                    },
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: warnaBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text(teks, style: const TextStyle(fontSize: 14, color: Colors.white)),
      ),
    );
  }
}

// AppBar putih dengan tombol kembali (halaman daftar, lupa password, dll)
AppBar appBarKembali(BuildContext context, String judul) {
  return AppBar(
    backgroundColor: Colors.white,
    elevation: 0,
    titleSpacing: 0,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: warnaJudul),
      onPressed: () => Navigator.pop(context),
    ),
    title: Text(
      judul,
      style: const TextStyle(
        color: warnaJudul,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}
