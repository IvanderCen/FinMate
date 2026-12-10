import 'package:flutter/material.dart';

import '../widgets/form_widgets.dart';

/// Ubah sesuai versi di pubspec.yaml bila ada update.
const String _versiAplikasi = '1.0.0';

class TentangAplikasiPage extends StatelessWidget {
  const TentangAplikasiPage({super.key});

  static const _fitur = [
    (Icons.receipt_long_outlined, 'Catat pemasukan & pengeluaran'),
    (Icons.pie_chart_outline, 'Analisis keuangan dengan grafik'),
    (Icons.account_balance_wallet_outlined, 'Budget bulanan per kategori'),
    (Icons.savings_outlined, 'Target tabungan & progresnya'),
    (Icons.notifications_none, 'Pengingat & peringatan anggaran'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaLatar,
      appBar: appBarKembali(context, 'Tentang Aplikasi'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  Image.asset(
                    'assets/images/logos/main-logo.png',
                    height: 90,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.account_balance_wallet,
                      size: 72,
                      color: warnaUtama,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'FinMate',
                    style: authStyle(size: 24, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Versi $_versiAplikasi',
                    style: authStyle(size: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'FinMate adalah aplikasi manajemen keuangan pribadi yang membantu '
                    'kamu mencatat transaksi, mengatur budget, dan mencapai target '
                    'tabungan dengan lebih mudah dan terarah.',
                    textAlign: TextAlign.center,
                    style: authStyle(size: 12, height: 1.6),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE3E8EF)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fitur Utama',
                          style: authStyle(size: 14, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                        for (final f in _fitur)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Icon(f.$1, size: 20, color: warnaUtama),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(f.$2, style: authStyle(size: 12)),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    '© 2026 FinMate. Hak cipta dilindungi.',
                    style: authStyle(size: 11, color: Colors.grey.shade600),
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
