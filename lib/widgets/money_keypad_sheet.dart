import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../utils/formatters.dart';

const Color _navy = Color(0xFF153354);

/// Membuka keypad nominal dari bawah layar.
///
/// Mengembalikan nominal baru, atau null jika pengguna menutup lembar tanpa
/// menyimpan. Nominal selalu bilangan bulat rupiah.
Future<int?> showMoneyKeypad(
  BuildContext context, {
  int initial = 0,
  String title = 'Masukkan Nominal',
  String? zeroLabel,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) => MoneyKeypadSheet(
      initial: initial,
      title: title,
      zeroLabel: zeroLabel,
    ),
  );
}

/// Lembar keypad: tampilan "Rp 1.500.000" yang berubah langsung, tulisan
/// terbilang, tombol tambah cepat, dan tombol angka 0-9 serta 000.
class MoneyKeypadSheet extends StatefulWidget {
  const MoneyKeypadSheet({
    super.key,
    this.initial = 0,
    this.title = 'Masukkan Nominal',
    this.maxDigits = 12,
    this.zeroLabel,
  });

  final int initial;
  final String title;

  /// Jika diisi, nominal 0 boleh disimpan dan tombol simpan memakai teks ini
  /// (misalnya "Tanpa budget"). Jika null, nominal harus lebih dari 0.
  final String? zeroLabel;

  /// Batas jumlah digit, supaya angka tidak melebihi kemampuan tampilan.
  final int maxDigits;

  @override
  State<MoneyKeypadSheet> createState() => _MoneyKeypadSheetState();
}

class _MoneyKeypadSheetState extends State<MoneyKeypadSheet> {
  late String _digits = widget.initial > 0 ? widget.initial.toString() : '';

  int get _value => _digits.isEmpty ? 0 : int.parse(_digits);

  void _tekan(String angka) {
    final baru = _digits + angka;
    // Angka nol di depan tidak berarti apa-apa.
    if (baru.replaceAll('0', '').isEmpty) return;
    if (baru.length > widget.maxDigits) return;
    setState(() => _digits = baru);
  }

  void _hapus() {
    if (_digits.isEmpty) return;
    setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  void _bersihkan() => setState(() => _digits = '');

  void _tambah(int jumlah) {
    final baru = (_value + jumlah).toString();
    if (baru.length > widget.maxDigits) return;
    setState(() => _digits = baru);
  }

  Widget _baris(List<Widget> anak) => Row(children: anak);

  Widget _angka(String angka, {String? label}) {
    return _Kunci(
      key: ValueKey('kunci-$angka'),
      label: label ?? angka,
      onTap: () => _tekan(angka),
      child: Text(
        angka,
        style: GoogleFonts.inter(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: _navy,
        ),
      ),
    );
  }

  Widget _chip(String teks, int jumlah) {
    return ActionChip(
      key: ValueKey('tambah-$jumlah'),
      label: Text(teks),
      labelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: _navy,
      ),
      backgroundColor: const Color(0xFFF1F6FA),
      side: BorderSide.none,
      onPressed: () => _tambah(jumlah),
    );
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.title,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _navy,
              ),
            ),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatRupiah(value),
                  key: const ValueKey('tampilan-nominal'),
                  style: GoogleFonts.inter(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    color: value == 0 ? Colors.grey.shade400 : _navy,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: Center(
                child: Text(
                  value == 0
                      ? 'Ketik nominal dengan tombol di bawah'
                      : terbilangRupiah(value),
                  key: const ValueKey('terbilang'),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _chip('+10 rb', 10000),
                const SizedBox(width: 8),
                _chip('+50 rb', 50000),
                const SizedBox(width: 8),
                _chip('+100 rb', 100000),
              ],
            ),
            const SizedBox(height: 8),
            _baris([_angka('1'), _angka('2'), _angka('3')]),
            _baris([_angka('4'), _angka('5'), _angka('6')]),
            _baris([_angka('7'), _angka('8'), _angka('9')]),
            _baris([
              _angka('000', label: 'Tiga nol'),
              _angka('0'),
              _Kunci(
                key: const ValueKey('kunci-hapus'),
                label: 'Hapus',
                onTap: _hapus,
                onLongPress: _bersihkan,
                child: const Icon(Icons.backspace_outlined, color: _navy),
              ),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: value > 0 || widget.zeroLabel != null
                    ? () => Navigator.pop(context, value)
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  value > 0
                      ? 'Simpan Nominal'
                      : (widget.zeroLabel ?? 'Masukkan nominal'),
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu tombol keypad dengan area sentuh 56 dp dan label untuk pembaca layar.
class _Kunci extends StatelessWidget {
  const _Kunci({
    super.key,
    required this.label,
    required this.onTap,
    required this.child,
    this.onLongPress,
  });

  final String label;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              onLongPress: onLongPress,
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}
