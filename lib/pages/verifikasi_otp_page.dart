import 'package:flutter/material.dart';
import 'widgets.dart';
import 'password_baru_page.dart';

class VerifikasiOtpPage extends StatefulWidget {
  final String email;

  const VerifikasiOtpPage({super.key, required this.email});

  @override
  State<VerifikasiOtpPage> createState() => _VerifikasiOtpPageState();
}

class _VerifikasiOtpPageState extends State<VerifikasiOtpPage> {
  final List<TextEditingController> kode =
      List.generate(4, (index) => TextEditingController());

  void verifikasi() {
    String otp = kode.map((c) => c.text).join();
    if (otp.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kode harus 4 digit')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PasswordBaruPage()),
    );
  }

  @override
  void dispose() {
    for (var c in kode) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBarKembali(context, 'Verifikasi'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 8),
              const Text(
                'Masukkan 4 Kode Digit yang dikirim ke',
                style: TextStyle(fontSize: 12),
              ),
              Text(
                widget.email,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (i) {
                  return Container(
                    width: 48,
                    height: 56,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    child: TextField(
                      controller: kode[i],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        counterText: '',
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: warnaBorder),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: warnaUtama, width: 1.5),
                        ),
                      ),
                      onChanged: (value) {
                        if (value.isNotEmpty && i < 3) {
                          FocusScope.of(context).nextFocus();
                        }
                      },
                    ),
                  );
                }),
              ),
              const SizedBox(height: 32),
              GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Kode dikirim ulang')),
                  );
                },
                child: const Text(
                  'Kirim Ulang Kode',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              TombolUtama(teks: 'Verifikasi', onPressed: verifikasi),
            ],
          ),
        ),
      ),
    );
  }
}
