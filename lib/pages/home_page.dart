
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notification_page.dart';
import 'target_page.dart';

const Color navy = Color(0xFF153354);
const Color blue = Color(0xFF4F8BFF);
const Color backgroundColor = Color(0xFFF5F7FB);

class _HomeSavingTarget {
  final String name;
  final double saved;
  final double goal;
  final DateTime deadline;
  final IconData icon;

  _HomeSavingTarget({
    required this.name,
    required this.saved,
    required this.goal,
    required this.deadline,
    required this.icon,
  });

  double get progress =>
      goal <= 0 ? 0.0 : (saved / goal).clamp(0.0, 1.0).toDouble();

  // Menggunakan ikon bawaan Flutter agar tidak membuat IconData dinamis.
  static IconData _getIcon(int? codePoint) {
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

  factory _HomeSavingTarget.fromJson(Map<String, dynamic> json) {
    return _HomeSavingTarget(
      name: json['name'] as String? ?? 'Target Tabungan',
      saved: (json['saved'] as num?)?.toDouble() ?? 0,
      goal: (json['goal'] as num?)?.toDouble() ?? 0,
      deadline: DateTime.tryParse(json['deadline'] as String? ?? '') ??
          DateTime.now(),
      icon: _getIcon(json['iconCodePoint'] as int?),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const String _targetsStorageKey = 'finmate_saving_targets';

  bool _hideBalance = false;
  bool _isLoadingTargets = true;
  List<_HomeSavingTarget> _targets = [];

  @override
  void initState() {
    super.initState();
    _loadSavingTargets();
  }

  Future<void> _loadSavingTargets() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedData = preferences.getString(_targetsStorageKey);

      if (savedData == null) {
        if (!mounted) return;

        setState(() {
          _targets = [
            _HomeSavingTarget(
              name: 'Laptop ROG',
              saved: 5000000,
              goal: 10000000,
              deadline: DateTime(2026, 12, 25),
              icon: Icons.laptop_mac,
            ),
          ];
          _isLoadingTargets = false;
        });
        return;
      }

      final decoded = jsonDecode(savedData) as List<dynamic>;

      final loadedTargets = decoded
          .map(
            (item) => _HomeSavingTarget.fromJson(
          Map<String, dynamic>.from(item as Map),
        ),
      )
          .toList();

      if (!mounted) return;

      setState(() {
        _targets = loadedTargets;
        _isLoadingTargets = false;
      });
    } catch (error) {
      debugPrint('Gagal memuat target pada Beranda: $error');

      if (!mounted) return;

      setState(() {
        _isLoadingTargets = false;
      });
    }
  }

  String _formatRupiah(num value) {
    final amount = value.round().toString();

    final formatted = amount.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => '.',
    );

    return 'Rp $formatted';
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

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  void _showNotIntegratedMessage(String pageName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Halaman $pageName akan dihubungkan saat integrasi tim.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NotificationPage(),
      ),
    );
  }

  void _openTargets() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const TargetPage(),
      ),
    ).then((_) {
      _loadSavingTargets();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    color: blue,
                    onRefresh: _loadSavingTargets,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        16,
                        12,
                        16,
                        18,
                      ),
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 16),
                        _buildBalanceCard(),
                        const SizedBox(height: 14),
                        _buildBudgetCard(),
                        const SizedBox(height: 18),
                        _buildSectionHeading(
                          'Target Tabungan',
                          onSeeAll: _openTargets,
                        ),
                        const SizedBox(height: 9),
                        _buildSavingTargetCard(),
                        const SizedBox(height: 18),
                        _buildSectionHeading(
                          'Transaksi Terakhir',
                          onSeeAll: () {
                            _showNotIntegratedMessage('Riwayat');
                          },
                        ),
                        const SizedBox(height: 8),
                        _buildTransaction(
                          icon: Icons.restaurant,
                          title: 'Sarapan Pagi',
                          date: 'Hari ini, 08.00',
                          amount: '- ${_formatRupiah(10000)}',
                        ),
                        _buildTransaction(
                          icon: Icons.restaurant,
                          title: 'Ngopi',
                          date: 'Kemarin, 11.00',
                          amount: '- ${_formatRupiah(20000)}',
                        ),
                      ],
                    ),
                  ),
                ),
                _buildBottomNavigation(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // HEADER BERANDA

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            color: Color(0xFFE6D8D8),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.person,
            color: Color(0xFF8A7777),
            size: 29,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hai, Ria',
                style: TextStyle(
                  color: navy,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Semangat kelola keuangan hari ini!',
                style: TextStyle(
                  color: navy,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Riwayat notifikasi',
          onPressed: _openNotifications,
          icon: const Icon(
            Icons.notifications_none,
            color: navy,
            size: 25,
          ),
        ),
      ],
    );
  }

  // KARTU SALDO

  Widget _buildBalanceCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(17, 15, 17, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF20213F),
            Color(0xFF285783),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Saldo Tersisa',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 30,
                  height: 30,
                ),
                onPressed: () {
                  setState(() {
                    _hideBalance = !_hideBalance;
                  });
                },
                icon: Icon(
                  _hideBalance
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ],
          ),
          Text(
            _hideBalance ? '••••••••' : _formatRupiah(300000),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          const Divider(
            color: Colors.white30,
            height: 15,
          ),
          Row(
            children: [
              Expanded(
                child: _balanceDetail(
                  'Pemasukan Bulan Ini',
                  150000,
                ),
              ),
              Container(
                width: 1,
                height: 35,
                color: Colors.white38,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _balanceDetail(
                  'Pengeluaran Bulan Ini',
                  150000,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _balanceDetail(String title, num amount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 9,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          _hideBalance ? '••••••' : _formatRupiah(amount),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // KARTU BUDGET

  Widget _buildBudgetCard() {
    const double usedBudget = 0.64;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFE8DADA),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Budget Oktober',
                  style: TextStyle(
                    color: navy,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                'Terpakai 64% · Sisa ${_formatRupiah(535000)}',
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: const LinearProgressIndicator(
              value: usedBudget,
              minHeight: 7,
              backgroundColor: Color(0xFFE8E1E1),
              color: Color(0xFF285783),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Makan sudah 85% dari budget. Hati-hati ya!',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  // JUDUL BAGIAN

  Widget _buildSectionHeading(
      String title, {
        required VoidCallback onSeeAll,
      }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: navy,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        InkWell(
          onTap: onSeeAll,
          borderRadius: BorderRadius.circular(8),
          child: const Padding(
            padding: EdgeInsets.symmetric(
              vertical: 4,
              horizontal: 2,
            ),
            child: Row(
              children: [
                Text(
                  'Lihat Semuanya',
                  style: TextStyle(
                    color: blue,
                    fontSize: 9,
                  ),
                ),
                SizedBox(width: 3),
                Icon(
                  Icons.chevron_right,
                  color: blue,
                  size: 15,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // KARTU TARGET TABUNGAN

  Widget _buildSavingTargetCard() {
    if (_isLoadingTargets) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: CircularProgressIndicator(
            strokeWidth: 2,
          ),
        ),
      );
    }

    if (_targets.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: const Color(0xFFE8DADA),
          ),
        ),
        child: const Text(
          'Belum ada target tabungan. Tambahkan target pertamamu.',
          style: TextStyle(
            color: Colors.black54,
            fontSize: 11,
          ),
        ),
      );
    }

    final target = _targets.first;
    final remainingDays =
        target.deadline.difference(DateTime.now()).inDays;

    return InkWell(
      onTap: _openTargets,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: const Color(0xFFE8DADA),
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 35,
                  height: 35,
                  decoration: const BoxDecoration(
                    color: Color(0xFF55E65B),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    target.icon,
                    color: const Color(0xFF153354),
                    size: 21,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        target.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: navy,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_formatRupiah(target.saved)} / '
                            '${_formatRupiah(target.goal)}',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    const Icon(
                      Icons.savings_outlined,
                      color: navy,
                      size: 18,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${(target.progress * 100).round()}%',
                      style: const TextStyle(
                        color: navy,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: target.progress,
                minHeight: 7,
                backgroundColor: const Color(0xFFE8E1E1),
                color: const Color(0xFF285783),
              ),
            ),
            const SizedBox(height: 7),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                remainingDays < 0
                    ? 'Batas waktu: ${_formatDate(target.deadline)}'
                    : '$remainingDays hari lagi hingga '
                    '${_formatDate(target.deadline)}',
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 8,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // TRANSAKSI TERAKHIR

  Widget _buildTransaction({
    required IconData icon,
    required String title,
    required String date,
    required String amount,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: const BoxDecoration(
              color: Color(0xFFFFDDAA),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: const Color(0xFFB87916),
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  date,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: const TextStyle(
              color: Color(0xFFD71920),
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // NAVIGASI BAWAH

  Widget _buildBottomNavigation() {
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 6, 5, 7),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Color(0xFFEEEEEE),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(
            Icons.home_outlined,
            'Home',
            selected: true,
            onTap: () {},
          ),
          _navItem(
            Icons.history,
            'Riwayat',
            onTap: () {
              _showNotIntegratedMessage('Riwayat');
            },
          ),
          GestureDetector(
            onTap: () {
              _showNotIntegratedMessage('Tambah Transaksi');
            },
            child: Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: Color(0xFF20213F),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add,
                color: Colors.white,
                size: 27,
              ),
            ),
          ),
          _navItem(
            Icons.show_chart,
            'Analisis',
            onTap: () {
              _showNotIntegratedMessage('Analisis');
            },
          ),
          _navItem(
            Icons.track_changes_outlined,
            'Target',
            onTap: _openTargets,
          ),
        ],
      ),
    );
  }

  Widget _navItem(
      IconData icon,
      String label, {
        bool selected = false,
        required VoidCallback onTap,
      }) {
    final color = selected ? navy : Colors.grey;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 7,
          vertical: 2,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: color,
              size: 20,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
