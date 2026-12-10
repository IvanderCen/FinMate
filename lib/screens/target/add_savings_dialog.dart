import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/saving_goal.dart';
import '../../services/auth_service.dart';
import '../../services/saving_goal_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/status_popup.dart';
import 'target_style.dart';

/// Dialog "Tambah Tabungan". Mengembalikan nominal yang ditabung (int) bila
/// berhasil, atau null bila dibatalkan. Controller dimiliki State ini.
class AddSavingsDialog extends StatefulWidget {
  const AddSavingsDialog({
    super.key,
    required this.service,
    required this.goal,
  });

  final SavingGoalService service;
  final SavingGoal goal;

  @override
  State<AddSavingsDialog> createState() => _AddSavingsDialogState();
}

class _AddSavingsDialogState extends State<AddSavingsDialog> {
  final _controller = TextEditingController();
  bool _saving = false;

  int get _remaining => widget.goal.targetAmount - widget.goal.currentAmount;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _showError(String message) {
    return StatusPopup.showError(
      context,
      title: 'Gagal Menabung',
      message: message,
    );
  }

  Future<void> _submit() async {
    if (_saving) return;
    final amount = int.tryParse(_controller.text.trim()) ?? 0;
    setState(() => _saving = true);
    try {
      await widget.service.addSavings(widget.goal, amount: amount);
      if (!mounted) return;
      Navigator.of(context).pop(amount);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      await _showError(e.message);
    } catch (e) {
      debugPrint('Gagal menambah tabungan: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      await _showError('Tabungan belum berhasil disimpan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      title: Text(
        'Tambah Tabungan',
        style: targetPoppins(size: 17, weight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.goal.title,
              style: targetPoppins(size: 14, weight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Sisa target ${formatRupiah(_remaining)}',
              style: targetPoppins(size: 11.5, color: Colors.black54),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              autofocus: true,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Nominal Tabungan (Rp)',
                prefixIcon: const Icon(Icons.savings_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _saving
                    ? null
                    : () => _controller.text = _remaining.toString(),
                child: Text(
                  'Penuhi sisa target',
                  style: targetPoppins(size: 11.5, color: targetBlue),
                ),
              ),
            ),
            Text(
              'Uang diambil dari Saldo Tersisa dan tidak dihitung sebagai '
              'pengeluaran.',
              style: targetPoppins(size: 10.5, color: Colors.black54),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text('Batal', style: targetPoppins(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: targetBlue,
            foregroundColor: Colors.white,
          ),
          onPressed: _saving ? null : _submit,
          child: Text(
            _saving ? 'Menyimpan...' : 'Simpan',
            style: targetPoppins(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
