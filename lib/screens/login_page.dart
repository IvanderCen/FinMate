import 'package:flutter/material.dart';
import 'package:finmate/services/auth_service.dart';
import 'package:finmate/widgets/form_widgets.dart';
import 'register_page.dart';
import 'lupa_password_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final _auth = AuthService();
  bool _loading = false;

  Future<void> prosesLogin() async {
    setState(() => _loading = true);
    try {
      await _auth.login(
        email: emailController.text,
        password: passwordController.text,
      );
      // Tidak perlu Navigator: AuthGate otomatis pindah ke halaman utama.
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
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 60),
              // ganti dengan Image.asset('assets/logo.png') kalau sudah ada logonya
              const Icon(Icons.account_balance_wallet, size: 64, color: warnaUtama),
              const SizedBox(height: 8),
              const Text(
                'FinMate',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: warnaJudul,
                ),
              ),
              const SizedBox(height: 4),
              const Text('Masuk untuk melanjutkan', style: TextStyle(fontSize: 12)),
              const SizedBox(height: 28),
              KolomInput(
                label: 'Email',
                hint: 'Email',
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
              const SizedBox(height: 20),
              TombolUtama(
                teks: _loading ? 'Memproses...' : 'Login',
                onPressed: _loading ? () {} : prosesLogin,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Belum punya akun? ', style: TextStyle(fontSize: 11)),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const RegisterPage()),
                      );
                    },
                    child: const Text(
                      'Daftar',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const LupaPasswordPage()),
                  );
                },
                child: const Text(
                  'Lupa password?',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
