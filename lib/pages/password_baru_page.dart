import 'package:flutter/material.dart';
import 'widgets.dart';

class PasswordBaruPage extends StatefulWidget {
  const PasswordBaruPage({super.key});

  @override
  State<PasswordBaruPage> createState() => _PasswordBaruPageState();
}

class _PasswordBaruPageState extends State<PasswordBaruPage> {
  final passwordController = TextEditingController();
  final konfirmasiController = TextEditingController();

  void simpan() {
    if (passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password baru harus diisi')),
      );
      return;
    }
    if (passwordController.text != konfirmasiController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Konfirmasi password tidak sama')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Password berhasil diubah')),
    );
    // kembali ke halaman login
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  void dispose() {
    passwordController.dispose();
    konfirmasiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBarKembali(context, 'Buat Password Baru'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Password baru anda harus berbeda dengan\npassword yang digunakan sebelumnya',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(height: 24),
              KolomInput(
                label: 'Password Baru',
                hint: 'Password',
                ikon: Icons.lock,
                password: true,
                controller: passwordController,
              ),
              const SizedBox(height: 14),
              KolomInput(
                label: 'Konfirmasi Password',
                hint: 'Password',
                ikon: Icons.lock,
                password: true,
                controller: konfirmasiController,
              ),
              const SizedBox(height: 24),
              TombolUtama(teks: 'Simpan', onPressed: simpan),
            ],
          ),
        ),
      ),
    );
  }
}
