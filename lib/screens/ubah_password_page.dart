import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/form_widgets.dart';

/// Halaman ganti password: password lama -> password baru -> konfirmasi.
class UbahPasswordPage extends StatefulWidget {
  const UbahPasswordPage({super.key, this.auth});

  /// Opsional: dipakai test untuk menyuntikkan service palsu.
  final AuthService? auth;

  @override
  State<UbahPasswordPage> createState() => _UbahPasswordPageState();
}

class _UbahPasswordPageState extends State<UbahPasswordPage> {
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _konfirmasi = TextEditingController();
  late final AuthService _auth = widget.auth ?? AuthService();
  bool _loading = false;

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _konfirmasi.dispose();
    super.dispose();
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _simpan() async {
    setState(() => _loading = true);
    try {
      await _auth.changePassword(
        oldPassword: _lama.text,
        newPassword: _baru.text,
        confirmPassword: _konfirmasi.text,
      );
      if (!mounted) return;
      _pesan('Password berhasil diubah.');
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
      appBar: appBarKembali(context, 'Ubah Password'),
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
                    'Masukkan password lama, lalu buat password baru (minimal 6 karakter).',
                    style: authStyle(size: 12, height: 1.5),
                  ),
                  const SizedBox(height: 22),
                  KolomInput(
                    label: 'Password Lama',
                    hint: 'Masukkan password lama...',
                    ikon: Icons.lock_outline,
                    controller: _lama,
                    password: true,
                  ),
                  const SizedBox(height: 16),
                  KolomInput(
                    label: 'Password Baru',
                    hint: 'Masukkan password baru...',
                    ikon: Icons.lock,
                    controller: _baru,
                    password: true,
                  ),
                  const SizedBox(height: 16),
                  KolomInput(
                    label: 'Konfirmasi Password Baru',
                    hint: 'Ulangi password baru...',
                    ikon: Icons.lock,
                    controller: _konfirmasi,
                    password: true,
                  ),
                  const SizedBox(height: 26),
                  TombolUtama(
                    teks: _loading ? 'Menyimpan...' : 'Simpan',
                    onPressed: _loading ? () {} : _simpan,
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
}
