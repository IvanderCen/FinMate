import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/saving_goal.dart';
import '../models/saving_log.dart';
import '../services/auth_service.dart';
import '../services/saving_goal_service.dart';
import '../widgets/status_popup.dart';

const Color targetNavy = Color(0xFF153354);
const Color targetBlue = Color(0xFF4F8BFF);
const Color targetBackground = Color(0xFFF4F6FB);
const Color targetSky = Color(0xFF1E9FE0);
const Color targetGreen = Color(0xFF3CFF3C);

TextStyle _poppins({
  double size = 12,
  FontWeight weight = FontWeight.w400,
  Color color = targetNavy,
}) {
  return GoogleFonts.poppins(fontSize: size, fontWeight: weight, color: color);
}

class TargetPage extends StatefulWidget {
  const TargetPage({super.key, this.service});

  /// Opsional: dipakai test untuk menyuntikkan service palsu.
  final SavingGoalService? service;

  @override
  State<TargetPage> createState() => _TargetPageState();
}

class _TargetPageState extends State<TargetPage> {
  late final SavingGoalService _service = widget.service ?? SavingGoalService();
  StreamSubscription<List<SavingGoal>>? _sub;
  StreamSubscription<List<SavingLog>>? _logSub;
  List<SavingLog> _logs = [];

  List<SavingGoal> targets = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _logSub = _service.watchLogs().listen((data) {
      if (!mounted) return;
      setState(() => _logs = data);
    }, onError: (Object e) => debugPrint('Gagal memuat riwayat tabungan: $e'));
    _sub = _service.watchGoals().listen(
      (data) {
        if (!mounted) return;
        setState(() {
          targets = data;
          _loading = false;
        });
      },
      onError: (Object e) {
        debugPrint('Gagal memuat target: $e');
        if (!mounted) return;
        setState(() => _loading = false);
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _logSub?.cancel();
    super.dispose();
  }

  String formatRupiah(num value) {
    final result = value.toInt().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return 'Rp $result';
  }

  String _formatDate(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  Future<void> showTargetForm({SavingGoal? existing}) async {
    final isEdit = existing != null;

    final success = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _TargetFormDialog(service: _service, existing: existing),
    );

    if (success != true || !mounted) return;
    await StatusPopup.showSuccess(
      context,
      title: isEdit ? 'Target Diperbarui!' : 'Target Ditambahkan!',
      message: isEdit
          ? 'Target tabungan berhasil diperbarui!'
          : 'Target tabungan baru berhasil ditambahkan!',
    );
  }

  /// Menyisihkan uang dari Saldo Tersisa ke target yang belum tercapai.
  Future<void> showAddSavings(SavingGoal target) async {
    final added = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddSavingsDialog(service: _service, goal: target),
    );

    if (added == null || !mounted) return;
    await StatusPopup.showSuccess(
      context,
      title: 'Tabungan Berhasil!',
      message: '${formatRupiah(added)} berhasil ditabung ke "${target.title}".',
    );
  }

  void deleteTarget(SavingGoal target) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            'Hapus Target?',
            style: _poppins(size: 17, weight: FontWeight.w700),
          ),
          content: Text(
            'Apakah kamu yakin ingin menghapus target "${target.title}"?'
            '${target.currentAmount > 0 ? '\n\nDana tabungan ${formatRupiah(target.currentAmount)} akan kembali ke saldo.' : ''}',
            style: _poppins(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Batal', style: _poppins(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () async {
                try {
                  await _service.deleteGoal(target);
                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                  if (!mounted) return;
                  await StatusPopup.showSuccess(
                    context,
                    title: 'Target Dihapus!',
                    message: target.currentAmount > 0
                        ? 'Target "${target.title}" berhasil dihapus dan ${formatRupiah(target.currentAmount)} dikembalikan ke saldo.'
                        : 'Target "${target.title}" berhasil dihapus.',
                  );
                } catch (e) {
                  debugPrint('Gagal menghapus target: $e');
                  if (!mounted) return;
                  await StatusPopup.showError(
                    context,
                    title: 'Gagal Menghapus',
                    message: e is AppException
                        ? e.message
                        : 'Gagal menghapus target "${target.title}".',
                  );
                }
              },
              child: Text('Hapus', style: _poppins(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void showTargetDetail(SavingGoal target) {
    final remaining = (target.targetAmount - target.currentAmount)
        .clamp(0, target.targetAmount)
        .toInt();
    final deadline = target.deadline;
    final daysLeft = deadline?.difference(DateTime.now()).inDays;

    final goalLogs = _logs.where((l) => l.goalId == target.id).take(5).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  target.title,
                  style: _poppins(size: 22, weight: FontWeight.w700),
                ),
                const SizedBox(height: 20),
                _detailRow(
                  'Target Tabungan',
                  formatRupiah(target.targetAmount),
                ),
                _detailRow(
                  'Sudah Terkumpul',
                  formatRupiah(target.currentAmount),
                ),
                _detailRow('Sisa Tabungan', formatRupiah(remaining)),
                _detailRow(
                  'Progress',
                  '${(target.progress * 100).toStringAsFixed(0)}%',
                ),
                _detailRow(
                  'Batas Waktu',
                  deadline == null ? '-' : _formatDate(deadline),
                ),
                _detailRow(
                  'Sisa Waktu',
                  daysLeft == null
                      ? '-'
                      : (daysLeft < 0 ? 'Lewat tenggat' : '$daysLeft hari'),
                ),
                if (goalLogs.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Riwayat Tabungan',
                    style: _poppins(size: 13, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  ...goalLogs.map(_logRow),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: targetBlue,
                          padding: const EdgeInsets.all(14),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          showTargetForm(existing: target);
                        },
                        child: Text(
                          'Edit',
                          style: _poppins(color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.red,
                          padding: const EdgeInsets.all(14),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          deleteTarget(target);
                        },
                        child: Text(
                          'Hapus',
                          style: _poppins(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  String _logLabel(SavingLog l) {
    switch (l.kind) {
      case SavingLogKind.deposit:
        return 'Tabungan ditambah';
      case SavingLogKind.initial:
        return 'Tabungan awal';
      case SavingLogKind.adjustment:
        return l.toGoal ? 'Penyesuaian (tambah)' : 'Penyesuaian (kurang)';
      case SavingLogKind.release:
        return 'Target dihapus';
    }
  }

  Widget _logRow(SavingLog l) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _logLabel(l),
                  style: _poppins(size: 12, weight: FontWeight.w500),
                ),
                Text(
                  _formatDate(l.createdAt),
                  style: _poppins(size: 10, color: Colors.grey),
                ),
              ],
            ),
          ),
          Text(
            '${l.toGoal ? '+' : '-'} ${formatRupiah(l.amount.abs())}',
            style: _poppins(
              size: 12,
              weight: FontWeight.w600,
              color: l.toGoal ? const Color(0xFF087A18) : Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: _poppins(color: Colors.black)),
          ),
          Text(value, style: _poppins(weight: FontWeight.w600)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalGoal = targets.fold<int>(0, (s, t) => s + t.targetAmount);
    final totalSaved = targets.fold<int>(0, (s, t) => s + t.currentAmount);

    final activeTargets = targets.where((t) => !t.isCompleted).toList();
    final doneTargets = targets.where((t) => t.isCompleted).toList();

    return Scaffold(
      backgroundColor: targetBackground,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    children: [
                      _buildSummaryCard(totalGoal, totalSaved),
                      const SizedBox(height: 24),
                      _buildSectionRow(
                        'Target Tabungan',
                        trailing: _buildNewTargetButton(),
                      ),
                      const SizedBox(height: 12),
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (targets.isEmpty)
                        _buildEmptyState()
                      else if (activeTargets.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Semua target sudah tercapai. Hebat!',
                            style: _poppins(color: Colors.grey),
                          ),
                        )
                      else
                        ...activeTargets.map(_buildTargetCard),
                      if (doneTargets.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _buildSectionRow('Target Tercapai'),
                        const SizedBox(height: 12),
                        ...doneTargets.map(_buildTargetCard),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Target', style: _poppins(size: 26, weight: FontWeight.w700)),
            Text(
              'Wujudkan impianmu satu per satu!',
              style: _poppins(size: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionRow(String title, {Widget? trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: _poppins(size: 17, weight: FontWeight.w600)),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildNewTargetButton() {
    return InkWell(
      onTap: () => showTargetForm(),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                border: Border.all(color: targetNavy, width: 1.6),
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Icon(Icons.add, size: 17, color: targetNavy),
            ),
            const SizedBox(width: 8),
            Text('Target Baru', style: _poppins(size: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(int totalGoal, int totalSaved) {
    final progress = totalGoal > 0
        ? (totalSaved / totalGoal).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [targetNavy, Color(0xFF285783)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: targetNavy.withValues(alpha: 0.15),
            blurRadius: 15,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Tabungan Terkumpul',
            style: _poppins(size: 13, color: Colors.white70),
          ),
          const SizedBox(height: 4),
          Text(
            formatRupiah(totalSaved),
            style: _poppins(
              size: 26,
              weight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progress keseluruhan',
                style: _poppins(size: 12, color: Colors.white70),
              ),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: _poppins(
                  size: 13,
                  weight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _progressBar(progress, height: 10),
          const SizedBox(height: 12),
          Text(
            'Dari total target ${formatRupiah(totalGoal)}',
            style: _poppins(size: 12, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _progressBar(double value, {double height = 10}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: LinearProgressIndicator(
        value: value,
        minHeight: height,
        backgroundColor: Colors.white,
        valueColor: const AlwaysStoppedAnimation<Color>(targetSky),
      ),
    );
  }

  Widget _buildTargetCard(SavingGoal target) {
    final completed = target.isCompleted;

    final deadline = target.deadline;
    final completedAt = target.completedAt;

    final footer = completed
        ? 'Selesai : ${completedAt == null ? '-' : _formatDate(completedAt)}'
        : (deadline == null
              ? 'Tanpa batas waktu'
              : 'Batas waktu : ${_formatDate(deadline)}');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      decoration: BoxDecoration(
        color: targetNavy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: targetGreen,
                  shape: BoxShape.circle,
                ),
                child: Icon(target.icon, color: targetNavy, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  target.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _poppins(
                    size: 17,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              InkWell(
                onTap: () => showTargetDetail(target),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      Text(
                        'Detail',
                        style: _poppins(size: 12, color: Colors.white),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.chevron_right,
                        color: Colors.white,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  '${formatRupiah(target.currentAmount)} / ${formatRupiah(target.targetAmount)}',
                  style: _poppins(size: 12, color: Colors.white),
                ),
              ),
              Text(
                '${(target.progress * 100).toStringAsFixed(0)} %',
                style: _poppins(
                  size: 12,
                  weight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _progressBar(target.progress),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  footer,
                  style: _poppins(size: 9, color: Colors.white),
                ),
              ),
              if (!completed)
                InkWell(
                  onTap: () => showAddSavings(target),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: targetGreen,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add, size: 14, color: targetNavy),
                        const SizedBox(width: 4),
                        Text(
                          'Tambah Tabungan',
                          style: _poppins(size: 10, weight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          const Icon(Icons.flag_outlined, size: 50, color: targetBlue),
          const SizedBox(height: 12),
          Text(
            'Belum Ada Target Tabungan',
            style: _poppins(weight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            'Tambahkan target pertamamu dan mulai menabung!',
            textAlign: TextAlign.center,
            style: _poppins(size: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _TargetFormDialog extends StatefulWidget {
  const _TargetFormDialog({required this.service, this.existing});

  final SavingGoalService service;
  final SavingGoal? existing;

  @override
  State<_TargetFormDialog> createState() => _TargetFormDialogState();
}

class _TargetFormDialogState extends State<_TargetFormDialog> {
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

  String _formatDate(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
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
        style: _poppins(size: 17, weight: FontWeight.w700),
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
                    style: _poppins(weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(_formatDate(_selectedDate), style: _poppins()),
                  TextButton.icon(
                    onPressed: _saving ? null : _pickDate,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      _isEdit ? 'Ubah Tanggal' : 'Pilih Tanggal',
                      style: _poppins(color: targetBlue),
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
          child: Text('Batal', style: _poppins(color: Colors.grey)),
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
            style: _poppins(color: Colors.white),
          ),
        ),
      ],
    );
  }
}

/// Dialog "Tambah Tabungan". Mengembalikan nominal yang ditabung (int) bila
/// berhasil, atau null bila dibatalkan. Controller dimiliki State ini.
class _AddSavingsDialog extends StatefulWidget {
  const _AddSavingsDialog({required this.service, required this.goal});

  final SavingGoalService service;
  final SavingGoal goal;

  @override
  State<_AddSavingsDialog> createState() => _AddSavingsDialogState();
}

class _AddSavingsDialogState extends State<_AddSavingsDialog> {
  final _controller = TextEditingController();
  bool _saving = false;

  int get _remaining => widget.goal.targetAmount - widget.goal.currentAmount;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _rupiah(num value) {
    final digits = value.toInt().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return 'Rp $digits';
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
        style: _poppins(size: 17, weight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.goal.title,
              style: _poppins(size: 14, weight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Sisa target ${_rupiah(_remaining)}',
              style: _poppins(size: 11.5, color: Colors.black54),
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
                  style: _poppins(size: 11.5, color: targetBlue),
                ),
              ),
            ),
            Text(
              'Uang diambil dari Saldo Tersisa dan tidak dihitung sebagai '
              'pengeluaran.',
              style: _poppins(size: 10.5, color: Colors.black54),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text('Batal', style: _poppins(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: targetBlue,
            foregroundColor: Colors.white,
          ),
          onPressed: _saving ? null : _submit,
          child: Text(
            _saving ? 'Menyimpan...' : 'Simpan',
            style: _poppins(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
