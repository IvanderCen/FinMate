import 'dart:async';

import 'package:finmate/services/auth_service.dart';
import 'package:finmate/widgets/form_widgets.dart';
import 'package:flutter/material.dart';

import '../widgets/status_popup.dart';

class LupaPasswordPage extends StatefulWidget {
  const LupaPasswordPage({super.key, this.auth});

  /// Opsional: dipakai test untuk menyuntikkan service palsu.
  final AuthService? auth;

  @override
  State<LupaPasswordPage> createState() => _LupaPasswordPageState();
}

class _LupaPasswordPageState extends State<LupaPasswordPage> {
  static const int _resendSeconds = 60;

  final emailController = TextEditingController();
  late final AuthService _auth = widget.auth ?? AuthService();

  bool _loading = false;
  bool _sent = false;
  int _cooldown = 0;
  Timer? _timer;

  Future<void> kirimLink() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final email = emailController.text.trim();
      await _auth.sendPasswordReset(email);
      if (!mounted) return;
      setState(() => _sent = true);
      _startCooldown();
      await StatusPopup.showSuccess(
        context,
        title: 'Link Terkirim!',
        message: 'Instruksi reset password telah dikirim ke $email.',
      );
    } on AppException catch (e) {
      if (!mounted) return;
      await StatusPopup.showError(
        context,
        title: 'Gagal Mengirim Link',
        message: e.message,
      );
    } catch (e) {
      debugPrint('Gagal mengirim reset password: $e');
      if (!mounted) return;
      await StatusPopup.showError(
        context,
        title: 'Gagal Mengirim Link',
        message: 'Terjadi kesalahan saat mengirim link reset. Coba lagi.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = _resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_cooldown <= 1) {
        t.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaLatar,
      appBar: appBarKembali(context, 'Lupa Password'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _sent ? _buildSent() : _buildForm(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          'Masukkan email untuk menerima link reset password',
          style: authStyle(size: 12),
        ),
        const SizedBox(height: 22),
        KolomInput(
          label: 'Email',
          hint: 'Masukkan email anda...',
          ikon: Icons.email,
          controller: emailController,
          tipe: TextInputType.emailAddress,
        ),
        const SizedBox(height: 26),
        TombolUtama(
          teks: _loading ? 'Mengirim...' : 'Kirim Link',
          onPressed: _loading ? () {} : kirimLink,
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Sudah ingat password? ', style: authStyle(size: 11)),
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
    );
  }

  Widget _buildSent() {
    final email = emailController.text.trim();

    return Column(
      children: [
        const SizedBox(height: 48),
        const Icon(Icons.mark_email_read_outlined, size: 72, color: warnaUtama),
        const SizedBox(height: 20),
        Text(
          'Cek email kamu',
          style: authStyle(size: 20, weight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Text(
          'Jika $email terdaftar, kami telah mengirim link untuk '
          'mengatur ulang password. Buka link tersebut, lalu masuk '
          'dengan password baru.\n\nTidak ada? Cek folder spam.',
          textAlign: TextAlign.center,
          style: authStyle(size: 12, height: 1.5),
        ),
        const SizedBox(height: 28),
        TombolUtama(
          teks: 'Kembali ke Login',
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: (_cooldown > 0 || _loading) ? null : kirimLink,
          child: Text(
            _cooldown > 0
                ? 'Kirim ulang dalam ${_cooldown}s'
                : 'Kirim ulang link',
            style: authStyle(size: 12, weight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}
