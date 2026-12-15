import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../utils/formatters.dart';
import 'money_keypad_sheet.dart';

/// Kolom nominal rupiah: menampilkan "Rp 1.500.000" dan membuka keypad saat
/// diketuk. Nilainya disimpan sebagai digit di [controller], jadi kode yang
/// sudah membaca `controller.text` tetap berfungsi.
class MoneyField extends StatelessWidget {
  const MoneyField({
    super.key,
    required this.controller,
    required this.label,
    this.icon,
    this.hint = 'Ketuk untuk mengisi',
    this.sheetTitle,
    this.zeroLabel,
    this.enabled = true,
    this.radius = 12,
    this.dense = false,
  });

  final TextEditingController controller;
  final String label;
  final IconData? icon;

  /// Teks abu-abu saat nominal masih 0.
  final String hint;

  /// Judul lembar keypad. Bawaannya sama dengan [label].
  final String? sheetTitle;

  /// Lihat [MoneyKeypadSheet.zeroLabel].
  final String? zeroLabel;
  final bool enabled;
  final double radius;
  final bool dense;

  static const Color _navy = Color(0xFF153354);

  Future<void> _buka(BuildContext context, int sekarang) async {
    final hasil = await showMoneyKeypad(
      context,
      initial: sekarang,
      title: sheetTitle ?? label,
      zeroLabel: zeroLabel,
    );
    if (hasil != null) controller.text = hasil.toString();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final nominal = int.tryParse(value.text.trim()) ?? 0;
        final border = BorderRadius.circular(radius);

        return Semantics(
          button: true,
          enabled: enabled,
          label:
              '$label, '
              '${nominal > 0 ? formatRupiah(nominal) : 'belum diisi'}, '
              'ketuk untuk mengubah',
          excludeSemantics: true,
          onTap: enabled ? () => _buka(context, nominal) : null,
          child: InkWell(
            borderRadius: border,
            onTap: enabled ? () => _buka(context, nominal) : null,
            child: InputDecorator(
              isEmpty: false,
              decoration: InputDecoration(
                labelText: label,
                floatingLabelBehavior: FloatingLabelBehavior.always,
                prefixIcon: icon == null ? null : Icon(icon),
                isDense: dense,
                enabled: enabled,
                border: OutlineInputBorder(borderRadius: border),
              ),
              child: Text(
                nominal > 0 ? formatRupiah(nominal) : hint,
                style: GoogleFonts.poppins(
                  fontSize: nominal > 0 ? 15 : 13,
                  fontWeight: nominal > 0 ? FontWeight.w600 : FontWeight.w400,
                  color: nominal > 0 ? _navy : Colors.grey.shade500,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
