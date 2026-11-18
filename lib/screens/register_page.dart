import 'package:flutter/material.dart';
import 'package:finmate/services/auth_service.dart';
import 'package:finmate/widgets/form_widgets.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final namaController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final konfirmasiController = TextEditingController();

  final _auth = AuthService();
  bool _loading = false;

  Future<void> prosesDaftar() async {
    setState(() => _loading = true);
    try {
      await _auth.register(
        name: namaController.text,
        email: emailController.text,
        password: passwordController.text,
        confirmPassword: konfirmasiController.text,
      );
      if (!mounted) return;
      // AuthGate sudah menampilkan halaman utama di bawah halaman ini,
      // jadi tutup semua halaman yang ditumpuk (Register) agar terlihat.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AppException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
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
      appBar: appBarKembali(context, 'Daftar Akun'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              const Text(
                'Buat akun untuk mulai mengelola keuanganmu',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 20),
              KolomInput(
                label: 'Nama Lengkap',
                hint: 'Masukkan nama anda...',
                ikon: Icons.person_outline,
                controller: namaController,
              ),
              const SizedBox(height: 14),
              KolomInput(
                label: 'Email',
                hint: 'Masukkan email anda...',
                ikon: Icons.email,
                controller: emailController,
                tipe: TextInputType.emailAddress,
              ),
              const SizedBox(height: 14),
              KolomInput(
                label: 'Password',
                hint: 'Password',
                ikon: Icons.lock,
                password: true,
                controller: passwordController,
              ),
              const SizedBox(height: 14),
              KolomInput(
                label: 'Konfirmasi Password',
                hint: 'Ketik Ulang Password',
                ikon: Icons.lock,
                password: true,
                controller: konfirmasiController,
              ),
              const SizedBox(height: 24),
              TombolUtama(
                teks: _loading ? 'Memproses...' : 'Daftar',
                onPressed: _loading ? () {} : prosesDaftar,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Sudah punya akun? ', style: TextStyle(fontSize: 11)),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Text(
                      'Login',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
