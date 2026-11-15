import 'package:flutter/material.dart';
import 'widgets.dart';
import 'verifikasi_otp_page.dart';

class LupaPasswordPage extends StatefulWidget {
  const LupaPasswordPage({super.key});

  @override
  State<LupaPasswordPage> createState() => _LupaPasswordPageState();
}

class _LupaPasswordPageState extends State<LupaPasswordPage> {
  final emailController = TextEditingController();

  void kirimKode() {
    if (emailController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email harus diisi')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VerifikasiOtpPage(email: emailController.text),
      ),
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBarKembali(context, 'Lupa Password'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Masukkan email untuk menerima kode verifikasi',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(height: 28),
              KolomInput(
                label: 'Email',
                hint: 'Masukkan email anda...',
                ikon: Icons.email,
                controller: emailController,
                tipe: TextInputType.emailAddress,
              ),
              const SizedBox(height: 14),
              TombolUtama(teks: 'Kirim', onPressed: kirimKode),
            ],
          ),
        ),
      ),
    );
  }
}
