import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  return GoogleFonts.poppins(
    fontSize: size,
    fontWeight: weight,
    color: color,
  );
}

class SavingTarget {
  String name;
  double saved;
  double goal;
  DateTime deadline;
  DateTime? completedAt;
  IconData icon;

  SavingTarget({
    required this.name,
    required this.saved,
    required this.goal,
    required this.deadline,
    required this.icon,
    this.completedAt,
  });

  double get progress {
    if (goal <= 0) return 0;
    return (saved / goal).clamp(0.0, 1.0);
  }

  bool get isCompleted => goal > 0 && saved >= goal;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'saved': saved,
      'goal': goal,
      'deadline': deadline.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'iconCodePoint': icon.codePoint,
      'iconFontFamily': icon.fontFamily,
      'iconFontPackage': icon.fontPackage,
      'iconMatchTextDirection': icon.matchTextDirection,
    };
  }

  static IconData _iconFromCodePoint(int? codePoint) {
    if (codePoint == Icons.laptop_mac.codePoint) return Icons.laptop_mac;
    if (codePoint == Icons.flight_takeoff.codePoint) {
      return Icons.flight_takeoff;
    }
    if (codePoint == Icons.savings_outlined.codePoint) {
      return Icons.savings_outlined;
    }
    return Icons.flag_outlined;
  }

  factory SavingTarget.fromJson(Map<String, dynamic> json) {
    return SavingTarget(
      name: json['name'] as String,
      saved: (json['saved'] as num).toDouble(),
      goal: (json['goal'] as num).toDouble(),
      deadline: DateTime.parse(json['deadline'] as String),
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.tryParse(json['completedAt'] as String),
      icon: _iconFromCodePoint(json['iconCodePoint'] as int?),
    );
  }
}

class TargetPage extends StatefulWidget {
  const TargetPage({super.key});

  @override
  State<TargetPage> createState() => _TargetPageState();
}

class _TargetPageState extends State<TargetPage> {
  late List<SavingTarget> targets;

  static const String _targetsStorageKey = 'finmate_saving_targets';

  @override
  void initState() {
    super.initState();
    targets = _defaultTargets();
    _loadTargets();
  }

  List<SavingTarget> _defaultTargets() {
    return [
      SavingTarget(
        name: 'Laptop ROG',
        saved: 5000000,
        goal: 10000000,
        deadline: DateTime(2026, 12, 25),
        icon: Icons.laptop_mac,
      ),
      SavingTarget(
        name: 'Liburan',
        saved: 750000,
        goal: 3000000,
        deadline: DateTime(2027, 3, 20),
        icon: Icons.flight_takeoff,
      ),
      SavingTarget(
        name: 'Dana Darurat',
        saved: 1500000,
        goal: 5000000,
        deadline: DateTime(2027, 6, 30),
        icon: Icons.savings_outlined,
      ),
    ];
  }

  Future<void> _loadTargets() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedData = preferences.getString(_targetsStorageKey);
      if (savedData == null) return;

      final decodedData = jsonDecode(savedData) as List<dynamic>;
      final loadedTargets = decodedData
          .map((item) => SavingTarget.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList();

      if (!mounted) return;
      setState(() => targets = loadedTargets);
    } catch (error) {
      debugPrint('Gagal memuat target: $error');
    }
  }

  Future<void> _saveTargets() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final encodedData = jsonEncode(
        targets.map((target) => target.toJson()).toList(),
      );
      await preferences.setString(_targetsStorageKey, encodedData);
    } catch (error) {
      debugPrint('Gagal menyimpan target: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data target belum berhasil disimpan.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String formatRupiah(double value) {
    final result = value.toInt().toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => '.',
        );
    return 'Rp $result';
  }

  String _formatDate(DateTime date) {
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  // ---------- FORM TAMBAH / EDIT (satu dialog untuk keduanya) ----------

  void showTargetForm({int? index}) {
    final existing = index == null ? null : targets[index];
    final isEdit = existing != null;

    final nameController = TextEditingController(text: existing?.name ?? '');
    final goalController = TextEditingController(
      text: existing == null ? '' : existing.goal.toInt().toString(),
    );
    final savedController = TextEditingController(
      text: existing == null ? '0' : existing.saved.toInt().toString(),
    );

    DateTime selectedDate =
        existing?.deadline ?? DateTime.now().add(const Duration(days: 90));

    InputDecoration deco(String label, IconData icon, {String? hint}) {
      return InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: Text(
                isEdit ? 'Edit Target Tabungan' : 'Tambah Target Tabungan',
                style: _poppins(size: 17, weight: FontWeight.w700),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: deco(
                        'Nama Target',
                        Icons.flag_outlined,
                        hint: 'Contoh: Beli Laptop',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: goalController,
                      keyboardType: TextInputType.number,
                      decoration: deco(
                        'Nominal Target (Rp)',
                        Icons.payments_outlined,
                        hint: 'Contoh: 10000000',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: savedController,
                      keyboardType: TextInputType.number,
                      decoration: deco(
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
                          Text(
                            _formatDate(selectedDate),
                            style: _poppins(),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: selectedDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2035),
                              );
                              if (date != null) {
                                setDialogState(() => selectedDate = date);
                              }
                            },
                            icon: const Icon(Icons.calendar_month),
                            label: Text(
                              isEdit ? 'Ubah Tanggal' : 'Pilih Tanggal',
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
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text('Batal', style: _poppins(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: targetBlue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final name = nameController.text.trim();
                    final goal = double.tryParse(goalController.text);
                    final saved = double.tryParse(savedController.text);

                    if (name.isEmpty ||
                        goal == null ||
                        goal <= 0 ||
                        saved == null ||
                        saved < 0 ||
                        saved > goal) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Periksa nama dan nominal tabungan. '
                            'Nominal terkumpul tidak boleh melebihi target.',
                          ),
                        ),
                      );
                      return;
                    }

                    final done = saved >= goal;

                    setState(() {
                      if (existing == null) {
                        targets.add(
                          SavingTarget(
                            name: name,
                            saved: saved,
                            goal: goal,
                            deadline: selectedDate,
                            icon: Icons.flag_outlined,
                            completedAt: done ? DateTime.now() : null,
                          ),
                        );
                      } else {
                        existing.name = name;
                        existing.goal = goal;
                        existing.saved = saved;
                        existing.deadline = selectedDate;
                        if (done) {
                          existing.completedAt ??= DateTime.now();
                        } else {
                          existing.completedAt = null;
                        }
                      }
                    });

                    await _saveTargets();

                    if (!mounted || !dialogContext.mounted) return;
                    Navigator.pop(dialogContext);

                    ScaffoldMessenger.of(this.context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isEdit
                              ? 'Target berhasil diperbarui!'
                              : 'Target tabungan berhasil ditambahkan!',
                        ),
                        backgroundColor: Colors.green,
                      ),
                    );
                  },
                  child: Text(
                    isEdit ? 'Simpan Perubahan' : 'Simpan',
                    style: _poppins(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    ).then((_) {
      nameController.dispose();
      goalController.dispose();
      savedController.dispose();
    });
  }

  void deleteTarget(int index) {
    final targetName = targets[index].name;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Hapus Target?', style: _poppins(size: 17, weight: FontWeight.w700)),
          content: Text(
            'Apakah kamu yakin ingin menghapus target "$targetName"?',
            style: _poppins(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Batal', style: _poppins(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () async {
                setState(() => targets.removeAt(index));
                await _saveTargets();
                if (!mounted || !dialogContext.mounted) return;
                Navigator.pop(dialogContext);
              },
              child: Text('Hapus', style: _poppins(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void showTargetDetail(SavingTarget target) {
    final remaining = (target.goal - target.saved).clamp(0.0, target.goal);
    final daysLeft = target.deadline.difference(DateTime.now()).inDays;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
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
                target.name,
                style: _poppins(size: 22, weight: FontWeight.w700),
              ),
              const SizedBox(height: 20),
              _detailRow('Target Tabungan', formatRupiah(target.goal)),
              _detailRow('Sudah Terkumpul', formatRupiah(target.saved)),
              _detailRow('Sisa Tabungan', formatRupiah(remaining)),
              _detailRow(
                'Progress',
                '${(target.progress * 100).toStringAsFixed(0)}%',
              ),
              _detailRow('Batas Waktu', _formatDate(target.deadline)),
              _detailRow(
                'Sisa Waktu',
                daysLeft < 0 ? 'Lewat tenggat' : '$daysLeft hari',
              ),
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
                        showTargetForm(index: targets.indexOf(target));
                      },
                      child: Text('Edit', style: _poppins(color: Colors.white)),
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
                        deleteTarget(targets.indexOf(target));
                      },
                      child: Text('Hapus', style: _poppins(color: Colors.white)),
                    ),
                  ),
                ],
              ),          
              const SizedBox(height: 12),
            ],
          ),
        );
      },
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
    final totalGoal = targets.fold<double>(0, (s, t) => s + t.goal);
    final totalSaved = targets.fold<double>(0, (s, t) => s + t.saved);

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
                      if (targets.isEmpty)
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


  Widget _buildSummaryCard(double totalGoal, double totalSaved) {
    final progress =
        totalGoal > 0 ? (totalSaved / totalGoal).clamp(0.0, 1.0) : 0.0;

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


  Widget _buildTargetCard(SavingTarget target) {
    final completed = target.isCompleted;

    final footer = completed
        ? 'Selesai : ${_formatDate(target.completedAt ?? target.deadline)}'
        : 'Batas waktu : ${_formatDate(target.deadline)}';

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
                  target.name,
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
                    '${formatRupiah(target.saved)} / ${formatRupiah(target.goal)}',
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
          Text(footer, style: _poppins(size: 9, color: Colors.white)),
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