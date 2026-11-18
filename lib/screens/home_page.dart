import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../models/transaction_model.dart';
import '../services/auth_service.dart';
import '../services/transaction_service.dart';
import 'notification_page.dart';
import 'profile_screen.dart';
import 'target_page.dart';

const Color navy = Color(0xFF153354);
const Color blue = Color(0xFF1F3FFF);
const Color primaryBlue = Color(0xFF2A5F99);
const Color backgroundColor = Color(0xFFF4F5FB);

TextStyle poppins({
  double size = 12,
  FontWeight weight = FontWeight.w400,
  Color color = navy,
  double? height,
}) {
  return GoogleFonts.poppins(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
}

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

  static IconData _getIcon(int? codePoint) {
    if (codePoint == Icons.laptop_mac.codePoint) return Icons.laptop_mac;
    if (codePoint == Icons.flight_takeoff.codePoint) {
      return Icons.flight_takeoff;
    }
    if (codePoint == Icons.savings_outlined.codePoint) {
      return Icons.savings_outlined;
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
  /// Dipanggil saat "Lihat Semuanya" pada Transaksi Terakhir ditekan.
  final VoidCallback? onSeeAllTransactions;

  const HomePage({super.key, this.onSeeAllTransactions});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const String _targetsStorageKey = 'finmate_saving_targets';

  final _authService = AuthService();
  final _transactionService = TransactionService();
  StreamSubscription<List<TransactionModel>>? _txSub;
  StreamSubscription<AppUser?>? _userSub;

  List<TransactionModel> _transactions = [];
  String _userName = '';

  bool _hideBalance = false;
  bool _isLoadingTargets = true;
  List<_HomeSavingTarget> _targets = [];

  @override
  void initState() {
    super.initState();
    _loadSavingTargets();

    _txSub = _transactionService.watchTransactions().listen(
      (data) {
        if (!mounted) return;
        setState(() => _transactions = data);
      },
      onError: (Object e) => debugPrint('Gagal memuat transaksi: $e'),
    );
    _userSub = _authService.watchCurrentUser().listen(
      (user) {
        if (!mounted) return;
        setState(() => _userName = user?.name ?? '');
      },
      onError: (Object e) => debugPrint('Gagal memuat user: $e'),
    );
  }

  @override
  void dispose() {
    _txSub?.cancel();
    _userSub?.cancel();
    super.dispose();
  }

  String get _firstName {
    final name = _userName.trim();
    return name.isEmpty ? 'Pengguna' : name.split(' ').first;
  }

  String _formatTxDate(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    final time =
        '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';
    if (diff == 0) return 'Hari ini, $time';
    if (diff == 1) return 'Kemarin, $time';
    return '${_formatDate(d)}, $time';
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
          .map((item) => _HomeSavingTarget.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList();

      if (!mounted) return;
      setState(() {
        _targets = loadedTargets;
        _isLoadingTargets = false;
      });
    } catch (error) {
      debugPrint('Gagal memuat target pada Beranda: $error');
      if (!mounted) return;
      setState(() => _isLoadingTargets = false);
    }
  }


  String _thousands(num value) {
    return value.round().toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => '.',
        );
  }

  String _formatRupiah(num value, {bool decimals = false}) {
    final base = 'Rp ${_thousands(value)}';
    return decimals ? '$base,00' : base;
  }

  String _formatDate(DateTime date) {
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
  }

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationPage()),
    );
  }

  void _openTargets() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TargetPage()),
    ).then((_) => _loadSavingTargets());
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
                    color: primaryBlue,
                    onRefresh: _loadSavingTargets,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 22),
                        _buildBalanceCard(),
                        const SizedBox(height: 18),
                        _buildBudgetCard(),
                        const SizedBox(height: 26),
                        _buildSectionHeading(
                          'Target Tabungan',
                          onSeeAll: _openTargets,
                        ),
                        const SizedBox(height: 12),
                        _buildSavingTargetCard(),
                        const SizedBox(height: 26),
                        _buildSectionHeading(
                          'Transaksi Terakhir',
                          onSeeAll: () {
                            final cb = widget.onSeeAllTransactions;
                            if (cb != null) cb();
                          },
                        ),
                        const SizedBox(height: 14),
                        if (_transactions.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'Belum ada transaksi.',
                              style: poppins(size: 12, color: Colors.black54),
                            ),
                          )
                        else
                          ..._transactions.take(3).map(_buildTransaction),
                      ],
                    ),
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
    return Row(
      children: [
        GestureDetector(
          onTap: _openProfile,
          child: Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              color: Color(0xFF9A9A9A),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, color: Color(0xFFE0E0E0), size: 34),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hai, $_firstName',
                style: poppins(size: 24, weight: FontWeight.w700, height: 1.2),
              ),
              Text(
                'Semangat kelola keuangan hari ini!',
                style: poppins(size: 12, height: 1.2),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Riwayat notifikasi',
          onPressed: _openNotifications,
          icon: const Icon(Icons.notifications_none, color: navy, size: 30),
        ),
      ],
    );
  }


  Widget _buildBalanceCard() {
    final summary = TransactionService.summarize(_transactions);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26153354),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            // Bagian atas (gelap + efek cahaya kanan atas)
            Stack(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(22, 20, 14, 18),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF15305A), Color(0xFF1C3F6E)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Saldo Tersisa',
                        style: poppins(
                          size: 15,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _hideBalance
                            ? '••••••••'
                            : _formatRupiah(summary.balance, decimals: true),
                        style: poppins(
                          size: 27,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: -40,
                  top: -50,
                  child: IgnorePointer(
                    child: Container(
                      width: 170,
                      height: 170,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [Color(0x40FFFFFF), Color(0x00FFFFFF)],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: IconButton(
                    onPressed: () =>
                        setState(() => _hideBalance = !_hideBalance),
                    icon: Icon(
                      _hideBalance
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ),
              ],
            ),

            // Bagian bawah (biru terang)
            Container(
              width: double.infinity,
              color: primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 22),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _balanceDetail('Pemasukan Bulan ini', summary.monthIncome),
                    ),
                    Container(width: 1, color: Colors.white70),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _balanceDetail('Pengeluaran Bulan ini', summary.monthExpense),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _balanceDetail(String title, num amount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: poppins(size: 11.5, color: Colors.white)),
        const SizedBox(height: 2),
        Text(
          _hideBalance ? '••••••' : _formatRupiah(amount),
          style: poppins(
            size: 15,
            weight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }


  Widget _buildBudgetCard() {
    const double usedBudget = 0.64;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Budget Oktober',
                  style: poppins(size: 12, weight: FontWeight.w700),
                ),
              ),
              Text(
                'Terpakai 64% · Sisa ${_thousands(535000)}',
                style: poppins(size: 10, color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _progressBar(usedBudget, height: 10),
          const SizedBox(height: 8),
          Text(
            'Makan sudah 85% dari budget. Hati-hati ya!',
            style: poppins(size: 10.5, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFDADDE6)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x14153354),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    );
  }

  Widget _progressBar(double value, {double height = 10}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: LinearProgressIndicator(
        value: value,
        minHeight: height,
        backgroundColor: const Color(0xFFDCDCDC),
        valueColor: const AlwaysStoppedAnimation<Color>(primaryBlue),
      ),
    );
  }


  Widget _buildSectionHeading(String title, {required VoidCallback onSeeAll}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: poppins(size: 17, weight: FontWeight.w600),
          ),
        ),
        InkWell(
          onTap: onSeeAll,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Row(
              children: [
                Text('Lihat Semuanya', style: poppins(size: 12, color: blue)),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right, color: navy, size: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }


  Widget _buildSavingTargetCard() {
    if (_isLoadingTargets) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (_targets.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(),
        child: Text(
          'Belum ada target tabungan. Tambahkan target pertamamu.',
          style: poppins(size: 12, color: Colors.black54),
        ),
      );
    }

    final target = _targets.first;
    final remainingDays = target.deadline.difference(DateTime.now()).inDays;

    return InkWell(
      onTap: _openTargets,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3CFF3C),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(target.icon, color: navy, size: 18),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    target.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: poppins(size: 16, weight: FontWeight.w600),
                  ),
                ),
                Column(
                  children: [
                    const Icon(
                      Icons.savings_outlined,
                      color: navy,
                      size: 26,
                    ),
                    Text(
                      '${(target.progress * 100).round()} %',
                      style: poppins(size: 10, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
            ),
            Transform.translate(
              offset: const Offset(0, -6),
              child: Text(
                '${_formatRupiah(target.saved)} / ${_formatRupiah(target.goal)}',
                style: poppins(size: 12),
              ),
            ),
            const SizedBox(height: 2),
            _progressBar(target.progress, height: 12),
            const SizedBox(height: 8),
            Text(
              remainingDays < 0
                  ? 'Batas waktu: ${_formatDate(target.deadline)}'
                  : '$remainingDays hari lagi hingga '
                      '${_formatDate(target.deadline)}',
              style: poppins(size: 9, color: Colors.black87),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildTransaction(TransactionModel t) {
    final income = t.isIncome;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: income ? const Color(0xFFD9F7C4) : const Color(0xFFFFE7B8),
              shape: BoxShape.circle,
            ),
            child: Icon(
              income ? Icons.account_balance_wallet : Icons.receipt_long,
              color: income ? const Color(0xFF2E7D32) : const Color(0xFFB87916),
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: poppins(size: 13, height: 1.5),
                ),
                Text(
                  _formatTxDate(t.createdAt),
                  style: poppins(size: 12, height: 1.5),
                ),
              ],
            ),
          ),
          Text(
            '${income ? '+' : '-'} ${_formatRupiah(t.amount)}',
            style: poppins(
              size: 17,
              weight: FontWeight.w600,
              color: income ? const Color(0xFF087A18) : const Color(0xFFB00000),
            ),
          ),
        ],
      ),
    );
  }
}
