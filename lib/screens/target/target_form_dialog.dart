import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/saving_goal.dart';
import '../../services/auth_service.dart';
import '../../services/saving_goal_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/status_popup.dart';
import 'target_style.dart';

class TargetFormDialog extends StatefulWidget {
  const TargetFormDialog({super.key, required this.service, this.existing});

  final SavingGoalService service;
  final SavingGoal? existing;

  @override
  State<TargetFormDialog> createState() => _TargetFormDialogState();
}

class _TargetFormDialogState extends State<TargetFormDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _goalController;
  late final TextEditingController _savedController;
  late DateTime _selectedDate;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.title ?? '');
    _goalController = TextEditingController(
      text: e == null ? '' : e.targetAmount.toString(),
    );
    _savedController = TextEditingController(
      text: e == null ? '0' : e.currentAmount.toString(),
    );
    _selectedDate = e?.deadline ?? DateTime.now().add(const Duration(days: 90));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _goalController.dispose();
    _savedController.dispose();
    super.dispose();
  }

  InputDecoration _deco(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date != null && mounted) {
      setState(() => _selectedDate = date);
    }
  }

  Future<void> _showError(String message) {
    return StatusPopup.showError(
      context,
      title: _isEdit ? 'Gagal Memperbarui' : 'Gagal Menyimpan',
      message: message,
    );
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _saving = true);

    final name = _nameController.text;
    final goal = int.tryParse(_goalController.text) ?? 0;
    final saved = int.tryParse(_savedController.text) ?? 0;

    try {
      final existing = widget.existing;
      if (existing == null) {
        await widget.service.addGoal(
          title: name,
          targetAmount: goal,
          currentAmount: saved,
          deadline: _selectedDate,
        );
      } else {
        await widget.service.updateGoal(
          existing,
          title: name,
          targetAmount: goal,
          currentAmount: saved,
          deadline: _selectedDate,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      await _showError(e.message);
    } catch (e) {
      debugPrint('Gagal menyimpan target: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      await _showError('Data target belum berhasil disimpan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      title: Text(
        _isEdit ? 'Edit Target Tabungan' : 'Tambah Target Tabungan',
        style: targetPoppins(size: 17, weight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: _deco(
                'Nama Target',
                Icons.flag_outlined,
                hint: 'Contoh: Beli Laptop',
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _goalController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: _deco(
                'Nominal Target (Rp)',
                Icons.payments_outlined,
                hint: 'Contoh: 10000000',
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _savedController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: _deco(
                'Tabungan Terkumpul (Rp)',
                Icons.savings_outlined,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: targetBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tanggal Target',
                    style: targetPoppins(weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(formatDateId(_selectedDate), style: targetPoppins()),
                  TextButton.icon(
                    onPressed: _saving ? null : _pickDate,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      _isEdit ? 'Ubah Tanggal' : 'Pilih Tanggal',
                      style: targetPoppins(color: targetBlue),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text('Batal', style: targetPoppins(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: targetBlue,
            foregroundColor: Colors.white,
          ),
          onPressed: _saving ? null : _submit,
          child: Text(
            _saving
                ? 'Menyimpan...'
                : (_isEdit ? 'Simpan Perubahan' : 'Simpan'),
            style: targetPoppins(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
