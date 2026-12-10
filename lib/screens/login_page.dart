import 'package:finmate/services/auth_service.dart';
import 'package:finmate/widgets/app_image.dart';
import 'package:finmate/widgets/form_widgets.dart';
import 'package:flutter/material.dart';

import '../widgets/status_popup.dart';
import 'lupa_password_page.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.auth});

  /// Opsional: dipakai test untuk menyuntikkan service palsu.
  final AuthService? auth;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  late final AuthService _auth = widget.auth ?? AuthService();
  bool _loading = false;

  Future<void> prosesLogin() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      await _auth.login(
        email: emailController.text,
        password: passwordController.text,
      );
    } on AppException catch (e) {
      if (!mounted) return;
      await StatusPopup.showError(
        context,
        title: 'Login Gagal',
        message: e.message,
      );
    } catch (e) {
      debugPrint('Gagal login: $e');
      if (!mounted) return;
      await StatusPopup.showError(
        context,
        title: 'Login Gagal',
        message: 'Terjadi kesalahan saat masuk. Coba lagi.',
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
      backgroundColor: warnaLatar,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 56),
                  const Center(
                    child: AppImage(assetPath: AppAssets.logo, size: 72),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'FinMate',
                    textAlign: TextAlign.center,
                    style: authStyle(size: 28, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Masuk untuk melanjutkan',
                    textAlign: TextAlign.center,
                    style: authStyle(size: 12),
                  ),
                  const SizedBox(height: 28),
                  KolomInput(
                    label: 'Email',
                    hint: 'Email',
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
                  const SizedBox(height: 22),
                  TombolUtama(
                    teks: _loading ? 'Memproses...' : 'Login',
                    onPressed: _loading ? () {} : prosesLogin,
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Belum punya akun? ', style: authStyle(size: 11)),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const RegisterPage(),
                            ),
                          );
                        },
                        child: Text(
                          'Daftar',
                          style: authStyle(size: 11, weight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LupaPasswordPage(),
                          ),
                        );
                      },
                      child: Text(
                        'Lupa password?',
                        style: authStyle(size: 11, weight: FontWeight.w700),
                      ),
                    ),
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
