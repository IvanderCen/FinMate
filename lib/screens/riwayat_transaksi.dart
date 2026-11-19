import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/transaction_model.dart';
import '../services/auth_service.dart';
import '../services/category_service.dart';
import '../services/transaction_service.dart';
import 'tambah_transaksi.dart';

class RiwayatTransaksi extends StatefulWidget {
  const RiwayatTransaksi({super.key});

  @override
  State<RiwayatTransaksi> createState() => _RiwayatTransaksiState();
}

class _RiwayatTransaksiState extends State<RiwayatTransaksi> {
  static const Color navy = Color(0xFF153354);
  static const Color background = Color(0xFFF1F6FA);

  final _transactionService = TransactionService();
  final _categoryService = CategoryService();
  StreamSubscription<List<TransactionModel>>? _txSub;
  StreamSubscription? _categorySub;

  List<TransactionModel> _transactions = [];
  Map<String, String> _categoryNames = {}; // id kategori -> nama
  bool _loading = true;
  String? _error;

  int selectedTab = 0;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    _txSub = _transactionService.watchTransactions().listen(
      (data) {
        if (!mounted) return;
        setState(() {
          _transactions = data;
          _loading = false;
          _error = null;
        });
      },
      onError: (Object e) {
        debugPrint('Gagal memuat transaksi: $e');
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = 'Gagal memuat transaksi.';
        });
      },
    );
    _categorySub = _categoryService.watchCategories().listen(
      (cats) {
        if (!mounted) return;
        setState(() => _categoryNames = {for (final c in cats) c.id: c.name});
      },
      onError: (Object e) => debugPrint('Gagal memuat kategori: $e'),
    );
  }

  @override
  void dispose() {
    _txSub?.cancel();
    _categorySub?.cancel();
    super.dispose();
  }

  String _categoryName(TransactionModel t) =>
      _categoryNames[t.categoryId] ?? 'Lainnya';

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<bool> _confirmAndDelete(TransactionModel t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: Text('Transaksi "${t.name}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return false;

    try {
      await _transactionService.deleteTransaction(t);
      return true;
    } on AppException catch (e) {
      _showSnack(e.message);
      return false;
    } catch (e) {
      debugPrint('Gagal menghapus transaksi: $e');
      _showSnack('Gagal menghapus transaksi.');
      return false;
    }
  }

  void _removeLocally(TransactionModel t) {
    if (!mounted) return;
    setState(() => _transactions.removeWhere((x) => x.id == t.id));
  }

  static const _bulanPendek = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  String _fullTime(DateTime d) {
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '${d.day} ${_bulanPendek[d.month - 1]} ${d.year}, $hh:$mm';
  }

  /// Detail transaksi dengan tombol Edit dan Hapus.
  Future<void> _showDetail(TransactionModel t) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _TransactionDetailSheet(
        transaction: t,
        categoryName: _categoryName(t),
        icon: categoryIcon(t),
        iconColor: categoryColor(t),
        amountText:
            '${t.isIncome ? '+' : '-'} ${formatAmount(t.amount)}',
        timeText: _fullTime(t.createdAt),
      ),
    );

    if (!mounted || action == null) return;

    if (action == 'edit') {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TambahTransaksi(existing: t)),
      );
    } else if (action == 'delete') {
      await _confirmAndDelete(t);
    }
  }

  List<TransactionModel> get filteredTransactions {
    final result = _transactions.where((transaction) {
      final matchesTab =
          selectedTab == 0 ||
          (selectedTab == 1 && transaction.type == TransactionType.income) ||
          (selectedTab == 2 && transaction.type == TransactionType.expense);

      final query = searchQuery.toLowerCase();

      final matchesSearch =
          transaction.name.toLowerCase().contains(query) ||
          _categoryName(transaction).toLowerCase().contains(query) ||
          (transaction.note ?? '').toLowerCase().contains(query);

      return matchesTab && matchesSearch;
    }).toList();

    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return result;
  }

  String dateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final transactionDate = DateTime(date.year, date.month, date.day);

    final difference = today.difference(transactionDate).inDays;

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    final formattedDate = '${date.day} ${months[date.month - 1]} ${date.year}';

    if (difference == 0) return 'Hari ini, $formattedDate';
    if (difference == 1) return 'Kemarin, $formattedDate';

    return formattedDate;
  }

  String formatAmount(int amount) {
    final digits = amount.abs().toString();
    final formatted = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp $formatted';
  }

  IconData categoryIcon(TransactionModel transaction) {
    final category = _categoryName(transaction).toLowerCase();

    if (category.contains('makan')) {
      return Icons.restaurant;
    }
    if (category.contains('transport')) {
      return Icons.directions_car;
    }
    if (category.contains('internet') || category.contains('kuota')) {
      return Icons.wifi;
    }
    if (category.contains('belanja')) {
      return Icons.shopping_bag;
    }
    if (category.contains('pendidikan') || category.contains('kuliah')) {
      return Icons.school;
    }

    if (transaction.type == TransactionType.income) {
      return Icons.account_balance_wallet;
    }

    return Icons.receipt_long;
  }

  Color categoryColor(TransactionModel transaction) {
    final category = _categoryName(transaction).toLowerCase();

    if (category.contains('makan')) {
      return const Color(0xFFFFE6AD);
    }
    if (category.contains('transport')) {
      return const Color(0xFF91BCF7);
    }
    if (category.contains('internet') || category.contains('kuota')) {
      return const Color(0xFFD0C3F5);
    }
    if (transaction.type == TransactionType.income) {
      return const Color(0xFF91F94C);
    }

    return const Color(0xFFE2E8F0);
  }

  @override
  Widget build(BuildContext context) {
    final transactions = filteredTransactions;

    final groupedTransactions = <String, List<TransactionModel>>{};

    for (final transaction in transactions) {
      final label = dateLabel(transaction.createdAt);

      groupedTransactions.putIfAbsent(label, () => []).add(transaction);
    }

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 24, 26, 18),
              child: Text(
                'Riwayat Transaksi',
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
            ),

            // Tab kategori transaksi
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: Container(
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: [
                    _buildTab('Semua', 0),
                    _buildTab('Pemasukan', 1),
                    _buildTab('Pengeluaran', 2),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: Container(
                height: 44,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  onChanged: (value) {
                    setState(() {
                      searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari transaksi...',
                    hintStyle: GoogleFonts.inter(fontSize: 14, color: navy),
                    prefixIcon: const Icon(Icons.search, color: navy),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),

            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text(_error!))
                      : transactions.isEmpty
                  ? _buildEmptyState()
                  : ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 26),
                      children: groupedTransactions.entries.map((entry) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.key,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: navy,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 16),

                            ...entry.value.map(
                              (transaction) =>
                                  _buildTransactionItem(transaction),
                            ),

                            const SizedBox(height: 24),
                          ],
                        );
                      }).toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(String label, int index) {
    final isSelected = selectedTab == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedTab = index;
          });
        },
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF2C659B) : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: isSelected ? Colors.white : navy,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionItem(TransactionModel transaction) {
    final isIncome = transaction.type == TransactionType.income;

    final note = transaction.note;
    final subtitle = (note == null || note.isEmpty)
        ? _categoryName(transaction)
        : '${_categoryName(transaction)} · $note';

    final row = Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: categoryColor(transaction),
            child: Icon(categoryIcon(transaction), color: navy, size: 23),
          ),

          const SizedBox(width: 24),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.name,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),

          Text(
            '${isIncome ? '+' : '-'} ${formatAmount(transaction.amount)}',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isIncome ? const Color(0xFF087A18) : Colors.red,
            ),
          ),
        ],
      ),
    );

    return Dismissible(
      key: ValueKey(transaction.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmAndDelete(transaction),
      onDismissed: (_) => _removeLocally(transaction),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _showDetail(transaction),
        child: row,
      ),
    );
  }
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 65,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              searchQuery.isNotEmpty
                  ? 'Transaksi tidak ditemukan'
                  : 'Belum ada transaksi',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: navy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              searchQuery.isNotEmpty
                  ? 'Coba gunakan kata kunci lain.'
                  : 'Transaksi yang kamu tambahkan akan muncul di sini.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}


class _TransactionDetailSheet extends StatelessWidget {
  const _TransactionDetailSheet({
    required this.transaction,
    required this.categoryName,
    required this.icon,
    required this.iconColor,
    required this.amountText,
    required this.timeText,
  });

  static const Color navy = Color(0xFF153354);

  final TransactionModel transaction;
  final String categoryName;
  final IconData icon;
  final Color iconColor;
  final String amountText;
  final String timeText;

  String get _natureText {
    switch (transaction.nature) {
      case TransactionNature.need:
        return 'Kebutuhan';
      case TransactionNature.want:
        return 'Keinginan';
      case null:
        return '-';
    }
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[600]),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.isIncome;
    final note = transaction.note;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(26, 12, 26, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: iconColor,
                  child: Icon(icon, color: navy, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    transaction.name,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: navy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              amountText,
              style: GoogleFonts.inter(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: isIncome ? const Color(0xFF087A18) : Colors.red,
              ),
            ),
            const SizedBox(height: 8),
            const Divider(),
            _row('Jenis', isIncome ? 'Pemasukan' : 'Pengeluaran'),
            _row('Kategori', categoryName),
            if (!isIncome) _row('Kebutuhan/Keinginan', _natureText),
            _row('Waktu', timeText),
            _row('Catatan', (note == null || note.isEmpty) ? '-' : note),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context, 'delete'),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context, 'edit'),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: navy,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
