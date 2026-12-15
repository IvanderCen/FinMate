import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/support_service.dart';
import '../widgets/form_widgets.dart';

/// Formulir pengaduan: nama, email, kategori kendala, deskripsi.
class KontakPage extends StatefulWidget {
  const KontakPage({super.key, this.auth, this.support});

  /// Opsional: dipakai test untuk menyuntikkan service palsu.
  final AuthService? auth;
  final SupportService? support;

  @override
  State<KontakPage> createState() => _KontakPageState();
}

class _KontakPageState extends State<KontakPage> {
  static const _kategori = [
    'Pengelolaan Keuangan',
    'Budget & Target Tabungan',
    'Analisis',
    'Akun & Login',
    'Lainnya',
  ];

  final _nama = TextEditingController();
  late final TextEditingController _email;
  final _deskripsi = TextEditingController();
  String _dipilih = _kategori.first;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(
      text: (widget.auth ?? AuthService()).currentUser?.email ?? '',
    );
  }

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _kirim() async {
    setState(() => _loading = true);
    try {
      await (widget.support ?? SupportService()).kirimPengaduan(
        nama: _nama.text,
        email: _email.text,
        kategori: _dipilih,
        deskripsi: _deskripsi.text,
      );
      if (!mounted) return;
      _pesan('Pesan terkirim. Terima kasih!');
      Navigator.pop(context);
    } on AppException catch (e) {
      if (!mounted) return;
      _pesan(e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaLatar,
      appBar: appBarKembali(context, 'Hubungi Kami'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Text(
                    'Ceritakan kendala yang kamu alami, tim FinMate akan membantu.',
                    style: authStyle(size: 12, height: 1.5),
                  ),
                  const SizedBox(height: 22),
                  KolomInput(
                    label: 'Nama Pengguna',
                    hint: 'Masukkan nama kamu...',
                    ikon: Icons.person_outline,
                    controller: _nama,
                  ),
                  const SizedBox(height: 16),
                  KolomInput(
                    label: 'Email',
                    hint: 'Masukkan email kamu...',
                    ikon: Icons.email_outlined,
                    controller: _email,
                    tipe: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Kategori Kendala',
                    style: authStyle(size: 12, weight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _dipilih,
                    isExpanded: true,
                    style: authStyle(size: 12),
                    decoration: _dekorasi(),
                    items: [
                      for (final k in _kategori)
                        DropdownMenuItem(value: k, child: Text(k)),
                    ],
                    onChanged: (v) => setState(() => _dipilih = v ?? _dipilih),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Deskripsi Masalah',
                    style: authStyle(size: 12, weight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _deskripsi,
                    maxLines: 5,
                    maxLength: 500,
                    style: authStyle(size: 12),
                    decoration: _dekorasi(
                      hint: 'Jelaskan masalah yang kamu alami...',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TombolUtama(
                    teks: _loading ? 'Mengirim...' : 'Kirim Pesan',
                    onPressed: _loading ? () {} : _kirim,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _dekorasi({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: authStyle(size: 11.5, color: Colors.grey.shade600),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: warnaBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: warnaUtama, width: 1.5),
      ),
    );
  }
}
