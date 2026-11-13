import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color targetNavy = Color(0xFF153354);
const Color targetBlue = Color(0xFF4F8BFF);
const Color targetBackground = Color(0xFFF5F7FB);

class SavingTarget {
  String name;
  double saved;
  double goal;
  DateTime deadline;
  IconData icon;

  SavingTarget({
    required this.name,
    required this.saved,
    required this.goal,
    required this.deadline,
    required this.icon,
  });

  double get progress {
    if (goal <= 0) return 0;
    return (saved / goal).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'saved': saved,
      'goal': goal,
      'deadline': deadline.toIso8601String(),
      'iconCodePoint': icon.codePoint,
      'iconFontFamily': icon.fontFamily,
      'iconFontPackage': icon.fontPackage,
      'iconMatchTextDirection': icon.matchTextDirection,
    };
  }

  static IconData _iconFromCodePoint(int? codePoint) {
    if (codePoint == Icons.laptop_mac.codePoint) {
      return Icons.laptop_mac;
    }
    if (codePoint == Icons.flight_takeoff.codePoint) {
      return Icons.flight_takeoff;
    }
    if (codePoint == Icons.savings_outlined.codePoint) {
      return Icons.savings_outlined;
    }
    if (codePoint == Icons.flag_outlined.codePoint) {
      return Icons.flag_outlined;
    }

    return Icons.flag_outlined;
  }

  factory SavingTarget.fromJson(Map<String, dynamic> json) {
    return SavingTarget(
      name: json['name'] as String,
      saved: (json['saved'] as num).toDouble(),
      goal: (json['goal'] as num).toDouble(),
      deadline: DateTime.parse(json['deadline'] as String),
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

      if (savedData == null) {
        return;
      }

      final decodedData = jsonDecode(savedData) as List<dynamic>;

      final loadedTargets = decodedData
          .map(
            (item) => SavingTarget.fromJson(
          Map<String, dynamic>.from(item as Map),
        ),
      )
          .toList();

      if (!mounted) return;

      setState(() {
        targets = loadedTargets;
      });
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

      await preferences.setString(
        _targetsStorageKey,
        encodedData,
      );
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
    final amount = value.toInt().toString();

    final result = amount.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => '.',
    );

    return 'Rp $result';
  }

  // =========================================================
  // TAMBAH TARGET
  // =========================================================

  void showAddTargetDialog() {
    final nameController = TextEditingController();
    final goalController = TextEditingController();
    final savedController = TextEditingController(text: '0');

    DateTime selectedDate = DateTime.now().add(
      const Duration(days: 90),
    );

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: const Text(
                'Tambah Target Tabungan',
                style: TextStyle(
                  color: targetNavy,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'Nama Target',
                        hintText: 'Contoh: Beli Laptop',
                        prefixIcon: const Icon(Icons.flag_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: goalController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Nominal Target (Rp)',
                        hintText: 'Contoh: 10000000',
                        prefixIcon: const Icon(Icons.payments_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: savedController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Tabungan Terkumpul (Rp)',
                        prefixIcon: const Icon(Icons.savings_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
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
                          const Text(
                            'Tanggal Target',
                            style: TextStyle(
                              color: targetNavy,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                            style: const TextStyle(
                              color: targetNavy,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: selectedDate,
                                firstDate: DateTime.now(),
                                lastDate: DateTime(2035),
                              );

                              if (date != null) {
                                setDialogState(() {
                                  selectedDate = date;
                                });
                              }
                            },
                            icon: const Icon(Icons.calendar_month),
                            label: const Text('Pilih Tanggal'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Batal'),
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

                    setState(() {
                      targets.add(
                        SavingTarget(
                          name: name,
                          saved: saved,
                          goal: goal,
                          deadline: selectedDate,
                          icon: Icons.flag_outlined,
                        ),
                      );
                    });

                    await _saveTargets();

                    if (!mounted || !dialogContext.mounted) return;

                    Navigator.pop(dialogContext);

                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Target tabungan berhasil ditambahkan!',
                        ),
                        backgroundColor: Colors.green,
                      ),
                    );
                  },
                  child: const Text('Simpan'),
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

  // =========================================================
  // EDIT TARGET
  // =========================================================

  void showEditTargetDialog(int index) {
    final target = targets[index];

    final nameController = TextEditingController(
      text: target.name,
    );

    final goalController = TextEditingController(
      text: target.goal.toInt().toString(),
    );

    final savedController = TextEditingController(
      text: target.saved.toInt().toString(),
    );

    DateTime selectedDate = target.deadline;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: const Text(
                'Edit Target Tabungan',
                style: TextStyle(
                  color: targetNavy,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'Nama Target',
                        prefixIcon: const Icon(Icons.flag_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: goalController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Nominal Target (Rp)',
                        prefixIcon: const Icon(Icons.payments_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: savedController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Tabungan Terkumpul (Rp)',
                        prefixIcon: const Icon(Icons.savings_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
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
                          const Text(
                            'Tanggal Target',
                            style: TextStyle(
                              color: targetNavy,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                            style: const TextStyle(
                              color: targetNavy,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: selectedDate.isBefore(
                                  DateTime.now(),
                                )
                                    ? DateTime.now()
                                    : selectedDate,
                                firstDate: DateTime.now(),
                                lastDate: DateTime(2035),
                              );

                              if (date != null) {
                                setDialogState(() {
                                  selectedDate = date;
                                });
                              }
                            },
                            icon: const Icon(Icons.calendar_month),
                            label: const Text('Ubah Tanggal'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Batal'),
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
                            'Periksa nama dan nominal. '
                                'Tabungan terkumpul tidak boleh melebihi target.',
                          ),
                        ),
                      );
                      return;
                    }

                    setState(() {
                      target.name = name;
                      target.goal = goal;
                      target.saved = saved;
                      target.deadline = selectedDate;
                    });

                    await _saveTargets();

                    if (!mounted || !dialogContext.mounted) return;

                    Navigator.pop(dialogContext);

                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(
                        content: Text('Target berhasil diperbarui!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  },
                  child: const Text('Simpan Perubahan'),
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

  // =========================================================
  // HAPUS TARGET
  // =========================================================

  void deleteTarget(int index) {
    final targetName = targets[index].name;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Target?'),
          content: Text(
            'Apakah kamu yakin ingin menghapus target "$targetName"?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () async {
                setState(() {
                  targets.removeAt(index);
                });

                await _saveTargets();

                if (!mounted || !dialogContext.mounted) return;

                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Hapus',
                style: TextStyle(
                  color: Colors.red,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // =========================================================
  // DETAIL TARGET
  // =========================================================

  void showTargetDetail(SavingTarget target) {
    final remaining = (target.goal - target.saved).clamp(
      0.0,
      target.goal,
    );

    final daysLeft = target.deadline.difference(DateTime.now()).inDays;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (context) {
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
                style: const TextStyle(
                  color: targetNavy,
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 20),
              _detailRow(
                'Target Tabungan',
                formatRupiah(target.goal),
              ),
              _detailRow(
                'Sudah Terkumpul',
                formatRupiah(target.saved),
              ),
              _detailRow(
                'Sisa Tabungan',
                formatRupiah(remaining),
              ),
              _detailRow(
                'Progress',
                '${(target.progress * 100).toStringAsFixed(0)}%',
              ),
              _detailRow(
                'Batas Waktu',
                '${target.deadline.day}/${target.deadline.month}/${target.deadline.year}',
              ),
              _detailRow(
                'Sisa Waktu',
                daysLeft < 0 ? 'Lewat tenggat' : '$daysLeft hari',
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: targetBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(14),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Tutup'),
                ),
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
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: targetNavy,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // TAMPILAN UTAMA
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final totalGoal = targets.fold<double>(
      0,
          (sum, target) => sum + target.goal,
    );

    final totalSaved = targets.fold<double>(
      0,
          (sum, target) => sum + target.saved,
    );

    return Scaffold(
      backgroundColor: targetBackground,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 500,
            ),
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _buildSummaryCard(
                        totalGoal,
                        totalSaved,
                      ),
                      const SizedBox(height: 25),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Target Saya',
                            style: TextStyle(
                              color: targetNavy,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${targets.length} Target',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (targets.isEmpty)
                        _buildEmptyState()
                      else
                        ...targets.asMap().entries.map((entry) {
                          return _buildTargetCard(
                            entry.value,
                            entry.key,
                          );
                        }),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: showAddTargetDialog,
                          icon: const Icon(Icons.add),
                          label: const Text('Tambah Target Baru'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: targetBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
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

  // =========================================================
  // HEADER
  // =========================================================

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Target Tabungan',
                  style: TextStyle(
                    color: targetNavy,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Wujudkan impianmu satu per satu!',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.flag_outlined,
              color: targetBlue,
              size: 25,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // KARTU RINGKASAN
  // =========================================================

  Widget _buildSummaryCard(
      double totalGoal,
      double totalSaved,
      ) {
    final progress = totalGoal > 0
        ? (totalSaved / totalGoal).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            targetNavy,
            Color(0xFF285783),
          ],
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
          const Text(
            'Total Tabungan Terkumpul',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            formatRupiah(totalSaved),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Progress keseluruhan',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: Colors.white24,
              color: const Color(0xFF76A5FF),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Dari total target ${formatRupiah(totalGoal)}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // KARTU TARGET
  // =========================================================

  Widget _buildTargetCard(
      SavingTarget target,
      int index,
      ) {
    final remaining = (target.goal - target.saved).clamp(
      0.0,
      target.goal,
    );

    final isCompleted = target.saved >= target.goal;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFF0F0F0),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1FF),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  target.icon,
                  color: targetBlue,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      target.name,
                      style: const TextStyle(
                        color: targetNavy,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${formatRupiah(target.saved)} / '
                          '${formatRupiah(target.goal)}',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'detail') {
                    showTargetDetail(target);
                  } else if (value == 'edit') {
                    showEditTargetDialog(index);
                  } else if (value == 'delete') {
                    deleteTarget(index);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'detail',
                    child: Text('Lihat Detail'),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit Target'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Hapus Target'),
                  ),
                ],
                icon: const Icon(
                  Icons.more_vert,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Progress',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
              Text(
                '${(target.progress * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                  color: targetBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: target.progress,
              minHeight: 9,
              backgroundColor: const Color(0xFFE8EDF5),
              color: isCompleted ? Colors.green : targetBlue,
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Icon(
                isCompleted
                    ? Icons.check_circle
                    : Icons.account_balance_wallet_outlined,
                size: 15,
                color: isCompleted ? Colors.green : Colors.grey,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isCompleted
                      ? 'Target berhasil tercapai!'
                      : 'Sisa ${formatRupiah(remaining)}',
                  style: TextStyle(
                    color: isCompleted ? Colors.green : Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                '${target.deadline.day}/'
                    '${target.deadline.month}/'
                    '${target.deadline.year}',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                showTargetDetail(target);
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: targetBlue,
                side: const BorderSide(
                  color: targetBlue,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Lihat Detail Target'),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // TAMPILAN KOSONG
  // =========================================================

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.flag_outlined,
            size: 50,
            color: targetBlue,
          ),
          SizedBox(height: 12),
          Text(
            'Belum Ada Target Tabungan',
            style: TextStyle(
              color: targetNavy,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Tambahkan target pertamamu dan mulai menabung!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}