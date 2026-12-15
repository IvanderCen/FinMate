import 'package:finmate/services/auth_service.dart';
import 'package:finmate/widgets/form_widgets.dart';
import 'package:flutter/material.dart';

import '../widgets/status_popup.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.auth});

  /// Opsional: dipakai test untuk menyuntikkan service palsu.
  final AuthService? auth;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final namaController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final konfirmasiController = TextEditingController();

  late final AuthService _auth = widget.auth ?? AuthService();
  bool _loading = false;

  Future<void> prosesDaftar() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final nama = namaController.text.trim();
      await _auth.register(
        name: nama,
        email: emailController.text,
        password: passwordController.text,
        confirmPassword: konfirmasiController.text,
      );
      if (!mounted) return;
      await StatusPopup.showSuccess(
        context,
        title: 'Pendaftaran Berhasil!',
        message: 'Akun atas nama "$nama" berhasil dibuat.',
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AppException catch (e) {
      if (!mounted) return;
      await StatusPopup.showError(
        context,
        title: 'Pendaftaran Gagal',
        message: e.message,
      );
    } catch (e) {
      debugPrint('Gagal mendaftar: $e');
      if (!mounted) return;
      await StatusPopup.showError(
        context,
        title: 'Pendaftaran Gagal',
        message: 'Terjadi kesalahan saat mendaftarkan akun. Coba lagi.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    namaController.dispose();
    emailController.dispose();
    passwordController.dispose();
    konfirmasiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaLatar,
      appBar: appBarKembali(context, 'Daftar Akun'),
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
                    'Buat akun untuk mulai mengelola keuanganmu',
                    style: authStyle(size: 12),
                  ),
                  const SizedBox(height: 22),
                  KolomInput(
                    label: 'Nama Lengkap',
                    hint: 'Masukkan nama anda...',
                    ikon: Icons.person_outline,
                    controller: namaController,
                  ),
                  const SizedBox(height: 16),
                  KolomInput(
                    label: 'Email',
                    hint: 'Masukkan email anda...',
                    ikon: Icons.email,
                    controller: emailController,
                    tipe: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),
                  KolomInput(
                    label: 'Password',
                    hint: 'Password',
                    ikon: Icons.lock,
                    password: true,
                    controller: passwordController,
                  ),
                  const SizedBox(height: 16),
                  KolomInput(
                    label: 'Konfirmasi Password',
                    hint: 'Ketik Ulang Password',
                    ikon: Icons.lock,
                    password: true,
                    controller: konfirmasiController,
                  ),
                  const SizedBox(height: 26),
                  TombolUtama(
                    teks: _loading ? 'Memproses...' : 'Daftar',
                    onPressed: _loading ? () {} : prosesDaftar,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Sudah punya akun? ', style: authStyle(size: 11)),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Text(
                          'Login',
                          style: authStyle(size: 11, weight: FontWeight.w700),
                        ),
                      ),
                    ],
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
