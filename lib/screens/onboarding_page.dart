import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/auth_service.dart';
import '../services/user_service.dart';

const Color _navy = Color(0xFF153354);
const Color _blue = Color(0xFF4F8BFF);
const Color _background = Color(0xFFF4F6FB);

TextStyle _p({
  double size = 12,
  FontWeight weight = FontWeight.w400,
  Color color = _navy,
}) {
  return GoogleFonts.poppins(fontSize: size, fontWeight: weight, color: color);
}

/// Halaman sambutan untuk pengguna baru: mengisi saldo awal (boleh dilewati).
/// Tidak perlu navigasi manual: begitu `onboarding_done` menjadi true,
/// AuthGate di main.dart otomatis menampilkan halaman utama.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.userName, this.userService});

  /// Opsional: dipakai test untuk menyuntikkan service palsu.
  final UserService? userService;

  final String userName;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  late final UserService _userService = widget.userService ?? UserService();
  final _controller = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _firstName {
    final name = widget.userName.trim();
    return name.isEmpty ? 'Pengguna' : name.split(' ').first;
  }

  String _rupiah(String digits) {
    if (digits.isEmpty) return 'Rp 0';
    final formatted = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return 'Rp $formatted';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (_saving) return;
    final text = _controller.text.trim();
    final amount = int.tryParse(text);
    if (amount == null) {
      _showMessage('Isi saldo awal, atau pilih "Lewati dulu".');
      return;
    }
    await _run(() => _userService.completeOnboarding(initialBalance: amount));
  }

  Future<void> _skip() async {
    if (_saving) return;
    await _run(_userService.skipOnboarding);
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _saving = true);
    try {
      await action();
      // Berhasil: halaman ini akan diganti oleh AuthGate, jadi tidak ada
      // setState/navigasi lagi di sini.
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(e.message);
    } catch (e) {
      debugPrint('Gagal menyimpan saldo awal: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('Gagal menyimpan. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: _navy,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet,
                      color: Colors.white,
                      size: 34,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Selamat datang, $_firstName!',
                    style: _p(size: 24, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Berapa saldo kamu saat ini? Angka ini jadi titik awal '
                    'Saldo Tersisa di Beranda. Kamu juga bisa melewatinya dan '
                    'mengaturnya nanti.',
                    style: _p(size: 13, color: Colors.black54),
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _controller,
                    enabled: !_saving,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Saldo Awal (Rp)',
                      hintText: 'Contoh: 1500000',
                      prefixIcon: const Icon(Icons.savings_outlined),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _controller,
                    builder: (context, value, _) => Text(
                      _rupiah(value.text.trim()),
                      style: _p(size: 12, color: Colors.black54),
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _saving ? null : _save,
                      child: Text(
                        _saving ? 'Menyimpan...' : 'Simpan & Mulai',
                        style: _p(
                          size: 14,
                          weight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: _saving ? null : _skip,
                      child: Text(
                        'Lewati dulu, atur nanti',
                        style: _p(size: 13, color: Colors.grey.shade700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
