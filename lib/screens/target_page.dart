import 'dart:async';

import 'package:flutter/material.dart';

import '../models/saving_goal.dart';
import '../models/saving_log.dart';
import '../services/auth_service.dart';
import '../services/saving_goal_service.dart';
import '../utils/formatters.dart';
import '../widgets/status_popup.dart';
import 'target/add_savings_dialog.dart';
import 'target/target_form_dialog.dart';
import 'target/target_style.dart';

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

  Future<void> showTargetForm({SavingGoal? existing}) async {
    final isEdit = existing != null;

    final success = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TargetFormDialog(service: _service, existing: existing),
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
      builder: (_) => AddSavingsDialog(service: _service, goal: target),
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
            style: targetPoppins(size: 17, weight: FontWeight.w700),
          ),
          content: Text(
            'Apakah kamu yakin ingin menghapus target "${target.title}"?'
            '${target.currentAmount > 0 ? '\n\nDana tabungan ${formatRupiah(target.currentAmount)} akan kembali ke saldo.' : ''}',
            style: targetPoppins(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Batal', style: targetPoppins(color: Colors.grey)),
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
              child: Text('Hapus', style: targetPoppins(color: Colors.red)),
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
                  style: targetPoppins(size: 22, weight: FontWeight.w700),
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
                  deadline == null ? '-' : formatDateId(deadline),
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
                    style: targetPoppins(size: 13, weight: FontWeight.w700),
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
                          style: targetPoppins(color: Colors.white),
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
                          style: targetPoppins(color: Colors.white),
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
                  style: targetPoppins(size: 12, weight: FontWeight.w500),
                ),
                Text(
                  formatDateId(l.createdAt),
                  style: targetPoppins(size: 10, color: Colors.grey),
                ),
              ],
            ),
          ),
          Text(
            '${l.toGoal ? '+' : '-'} ${formatRupiah(l.amount.abs())}',
            style: targetPoppins(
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
            child: Text(label, style: targetPoppins(color: Colors.black)),
          ),
          Text(value, style: targetPoppins(weight: FontWeight.w600)),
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
                            style: targetPoppins(color: Colors.grey),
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
            Text(
              'Target',
              style: targetPoppins(size: 26, weight: FontWeight.w700),
            ),
            Text(
              'Wujudkan impianmu satu per satu!',
              style: targetPoppins(size: 12, color: Colors.grey),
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
        Text(title, style: targetPoppins(size: 17, weight: FontWeight.w600)),
        ?trailing,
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
            Text('Target Baru', style: targetPoppins(size: 11)),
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
            style: targetPoppins(size: 13, color: Colors.white70),
          ),
          const SizedBox(height: 4),
          Text(
            formatRupiah(totalSaved),
            style: targetPoppins(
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
                style: targetPoppins(size: 12, color: Colors.white70),
              ),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: targetPoppins(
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
            style: targetPoppins(size: 12, color: Colors.white70),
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
        ? 'Selesai : ${completedAt == null ? '-' : formatDateId(completedAt)}'
        : (deadline == null
              ? 'Tanpa batas waktu'
              : 'Batas waktu : ${formatDateId(deadline)}');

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
                  style: targetPoppins(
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
                        style: targetPoppins(size: 12, color: Colors.white),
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
                  style: targetPoppins(size: 12, color: Colors.white),
                ),
              ),
              Text(
                '${(target.progress * 100).toStringAsFixed(0)} %',
                style: targetPoppins(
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
                  style: targetPoppins(size: 9, color: Colors.white),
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
                          style: targetPoppins(
                            size: 10,
                            weight: FontWeight.w600,
                          ),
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
            style: targetPoppins(weight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            'Tambahkan target pertamamu dan mulai menabung!',
            textAlign: TextAlign.center,
            style: targetPoppins(size: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
