import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../services/analysis_service.dart';
import '../services/auth_service.dart';
import '../services/budget_service.dart';
import '../services/category_service.dart';
import '../services/transaction_service.dart';
import '../widgets/donut_chart.dart';
import '../widgets/spending_bar_chart.dart';
import '../widgets/status_popup.dart';

const Color _navy = Color(0xFF153354);
const Color _primary = Color(0xFF2A5F99);
const Color _background = Color(0xFFF4F5FB);
const Color _red = Color(0xFFB00000);
const Color _green = Color(0xFF087A18);
const Color _needColor = Color(0xFF2A5F99);
const Color _wantColor = Color(0xFFA87510);

TextStyle _p({
  double size = 12,
  FontWeight weight = FontWeight.w400,
  Color color = _navy,
}) => GoogleFonts.poppins(fontSize: size, fontWeight: weight, color: color);

const _monthNames = [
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
const _shortMonths = [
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

String _monthLabel(DateTime m) => '${_monthNames[m.month - 1]} ${m.year}';

String _rupiah(int value) {
  final digits = value.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => '.',
  );
  return '${value < 0 ? '-' : ''}Rp $digits';
}

class AnalisisPage extends StatefulWidget {
  const AnalisisPage({
    super.key,
    this.transactionService,
    this.categoryService,
    this.budgetService,
  });

  /// Opsional: dipakai test untuk menyuntikkan service palsu.
  final TransactionService? transactionService;
  final CategoryService? categoryService;
  final BudgetService? budgetService;

  @override
  State<AnalisisPage> createState() => _AnalisisPageState();
}

class _AnalisisPageState extends State<AnalisisPage> {
  late final TransactionService _transactionService =
      widget.transactionService ?? TransactionService();
  late final CategoryService _categoryService =
      widget.categoryService ?? CategoryService();
  late final BudgetService _budgetService =
      widget.budgetService ?? BudgetService();

  StreamSubscription<List<TransactionModel>>? _txSub;
  StreamSubscription<List<CategoryModel>>? _catSub;
  StreamSubscription<List<BudgetModel>>? _budgetSub;

  List<TransactionModel> _transactions = [];
  List<CategoryModel> _categories = [];
  List<BudgetModel> _budgets = [];

  late DateTime _month;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);

    _txSub = _transactionService.watchTransactions().listen((data) {
      if (!mounted) return;
      setState(() => _transactions = data);
    }, onError: (Object e) => debugPrint('Gagal memuat transaksi: $e'));
    _catSub = _categoryService.watchCategories().listen((data) {
      if (!mounted) return;
      setState(() => _categories = data);
    }, onError: (Object e) => debugPrint('Gagal memuat kategori: $e'));
    _listenBudgets();
  }

  void _listenBudgets() {
    _budgetSub?.cancel();
    _budgetSub = _budgetService.watchBudgets(_month).listen((data) {
      if (!mounted) return;
      setState(() => _budgets = data);
    }, onError: (Object e) => debugPrint('Gagal memuat budget: $e'));
  }

  @override
  void dispose() {
    _txSub?.cancel();
    _catSub?.cancel();
    _budgetSub?.cancel();
    super.dispose();
  }

  void _changeMonth(DateTime month) {
    setState(() {
      _month = month;
      _budgets = [];
    });
    _listenBudgets();
  }

  Map<String, String> get _categoryNames => {
    for (final c in _categories) c.id: c.name,
  };

  String _nameOf(String id) => _categoryNames[id] ?? 'Lainnya';

  @override
  Widget build(BuildContext context) {
    final analysis = MonthAnalysis.from(_transactions, _month);

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Text(
                  'Analisis Keuangan',
                  style: _p(size: 22, weight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                _buildTabs(),
                const SizedBox(height: 16),
                _buildMonthPicker(),
                const SizedBox(height: 14),
                if (_tab == 0) _buildSummaryTab(analysis),
                if (_tab == 1) _buildBudgetTab(analysis),
                if (_tab == 2) _buildNeedWantTab(analysis),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- TAB & PEMILIH BULAN ----------

  Widget _buildTabs() {
    const labels = ['Rangkuman', 'Budget', 'Need vs Wants'];

    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _primary),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _tab = i),
                child: Container(
                  margin: const EdgeInsets.all(3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _tab == i ? _primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: Text(
                    labels[i],
                    style: _p(
                      size: 12,
                      color: _tab == i ? Colors.white : _primary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMonthPicker() {
    final now = DateTime.now();
    final options = [
      for (var i = 0; i < 12; i++) DateTime(now.year, now.month - i),
    ];

    return Align(
      alignment: Alignment.centerLeft,
      child: PopupMenuButton<DateTime>(
        onSelected: _changeMonth,
        itemBuilder: (_) => [
          for (final m in options)
            PopupMenuItem<DateTime>(
              value: m,
              child: Text(_monthLabel(m), style: _p()),
            ),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFD0D4DE)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_monthLabel(_month), style: _p(size: 11)),
              const SizedBox(width: 6),
              const Icon(Icons.keyboard_arrow_down, size: 18, color: _navy),
            ],
          ),
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: const Color(0xFFDADDE6)),
  );

  IconData _iconFor(String categoryName) {
    final n = categoryName.toLowerCase();
    if (n.contains('makan')) return Icons.restaurant;
    if (n.contains('transport')) return Icons.directions_car;
    if (n.contains('pendidikan') || n.contains('kuliah')) return Icons.school;
    if (n.contains('belanja')) return Icons.shopping_bag_outlined;
    if (n.contains('tagihan') || n.contains('internet')) {
      return Icons.receipt_long;
    }
    if (n.contains('hibur')) return Icons.movie_outlined;
    return Icons.category_outlined;
  }

  // ---------- TAB 1: RANGKUMAN ----------

  Widget _buildSummaryTab(MonthAnalysis a) {
    final peak = a.peakDay;
    String? peakText;
    if (peak != null) {
      final kind = a.isWeekend[peak - 1] ? 'akhir pekan' : 'hari biasa';
      peakText =
          'Tertinggi di $kind: $peak ${_shortMonths[_month.month - 1]}, '
          '${_rupiah(a.dailyTotals[peak - 1])}';
    }

    final top = a.topCategory;
    final change = a.changePercent;

    return Column(
      children: [
        // Pola pengeluaran
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pola Pengeluaran',
                style: _p(size: 14, weight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8ECF6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  peakText ?? 'Belum ada pengeluaran bulan ini.',
                  style: _p(size: 9.5),
                ),
              ),
              const SizedBox(height: 16),
              SpendingBarChart(values: a.dailyTotals, isWeekend: a.isWeekend),
              const SizedBox(height: 10),
              Row(
                children: [
                  _legendDot(const Color(0xFF8EAACF)),
                  const SizedBox(width: 6),
                  Text('Hari Biasa', style: _p(size: 9, color: Colors.black54)),
                  const SizedBox(width: 18),
                  _legendDot(_primary),
                  const SizedBox(width: 6),
                  Text('Weekend', style: _p(size: 9, color: Colors.black54)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Kategori terbesar
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kategori Terbesar',
                style: _p(size: 12, weight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              if (top == null)
                Text(
                  'Belum ada pengeluaran bulan ini.',
                  style: _p(size: 11, color: Colors.black54),
                )
              else
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFE7B8),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _iconFor(_nameOf(top.key)),
                        color: const Color(0xFFB87916),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _nameOf(top.key),
                          style: _p(size: 13, weight: FontWeight.w500),
                        ),
                        Text(
                          '${_rupiah(top.value)} '
                          '(${(top.value * 100 / a.totalExpense).toStringAsFixed(1).replaceAll('.', ',')}%)',
                          style: _p(size: 10, color: Colors.black54),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Bulan ini vs bulan lalu
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bulan Ini vs Bulan Lalu',
                style: _p(size: 12, weight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              if (change == null)
                Text(
                  'Belum ada data bulan lalu untuk dibandingkan.',
                  style: _p(size: 11, color: Colors.black54),
                )
              else
                Row(
                  children: [
                    Icon(
                      change >= 0 ? Icons.trending_up : Icons.trending_down,
                      color: _navy,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: _p(size: 12),
                          children: [
                            const TextSpan(text: 'Pengeluaran '),
                            TextSpan(
                              text: change >= 0
                                  ? 'naik $change%'
                                  : 'turun ${-change}%',
                              style: _p(
                                size: 12,
                                weight: FontWeight.w700,
                                color: change >= 0 ? _red : _green,
                              ),
                            ),
                            const TextSpan(text: ' dibanding bulan lalu'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legendDot(Color color) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(2),
    ),
  );

  // ---------- TAB 2: BUDGET ----------

  /// Baris budget + pemakaiannya, diurutkan dari pemakaian tertinggi.
  List<({BudgetModel budget, int used, double ratio})> _budgetRows(
    MonthAnalysis a,
  ) {
    final rows = [
      for (final b in _budgets)
        (
          budget: b,
          used: a.categoryTotals[b.categoryId] ?? 0,
          ratio: b.amountLimit > 0
              ? (a.categoryTotals[b.categoryId] ?? 0) / b.amountLimit
              : 0.0,
        ),
    ];
    rows.sort((x, y) => y.ratio.compareTo(x.ratio));
    return rows;
  }

  Widget _buildBudgetTab(MonthAnalysis a) {
    final rows = _budgetRows(a);
    final totalBudget = rows.fold<int>(0, (s, r) => s + r.budget.amountLimit);
    final totalUsed = rows.fold<int>(0, (s, r) => s + r.used);
    final usedRatio = totalBudget > 0 ? totalUsed / totalBudget : 0.0;
    final remaining = totalBudget - totalUsed;

    return Column(
      children: [
        // Total budget
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(
            color: _primary,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Total Budget Bulan ini',
                      style: _p(size: 11, color: Colors.white),
                    ),
                  ),
                  Text(
                    _monthLabel(_month),
                    style: _p(size: 11, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                _rupiah(totalBudget),
                style: _p(
                  size: 24,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: usedRatio.clamp(0.0, 1.0).toDouble(),
                  minHeight: 9,
                  backgroundColor: const Color(0xFF6C8CE0),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Terpakai ${(usedRatio * 100).round()}%',
                      style: _p(size: 10, color: Colors.white),
                    ),
                  ),
                  Text(
                    remaining >= 0
                        ? 'Sisa ${_rupiah(remaining)}'
                        : 'Melebihi ${_rupiah(-remaining)}',
                    style: _p(size: 10, color: Colors.white),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Daftar kategori
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Kategori',
                      style: _p(size: 12, weight: FontWeight.w600),
                    ),
                  ),
                  InkWell(
                    onTap: _showBudgetSheet,
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text(
                        'Atur Budget',
                        style: _p(
                          size: 11,
                          weight: FontWeight.w500,
                          color: const Color(0xFF1F3FFF),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Belum ada budget untuk ${_monthLabel(_month)}. '
                    'Ketuk "Atur Budget" untuk membuatnya.',
                    style: _p(size: 11, color: Colors.black54),
                  ),
                )
              else
                for (final r in rows) _buildBudgetRow(r),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBudgetRow(({BudgetModel budget, int used, double ratio}) r) {
    final percent = (r.ratio * 100).round();
    final hot = r.ratio >= 0.8;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(_nameOf(r.budget.categoryId), style: _p(size: 12)),
              ),
              Text(
                '${_rupiah(r.used)} - $percent%',
                style: _p(size: 9.5, color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: r.ratio.clamp(0.0, 1.0).toDouble(),
              minHeight: 8,
              backgroundColor: const Color(0xFFDCDCDC),
              valueColor: AlwaysStoppedAnimation<Color>(hot ? _red : _primary),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showBudgetSheet() async {
    final expenseCategories =
        _categories.where((c) => c.type == TransactionType.expense).toList()
          ..sort((a, b) => a.name.compareTo(b.name));

    if (expenseCategories.isEmpty) {
      await StatusPopup.showError(
        context,
        title: 'Kategori Belum Tersedia',
        message: 'Kategori pengeluaran belum tersedia.',
      );
      return;
    }

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _BudgetSheet(
        title: 'Atur Budget ${_monthLabel(_month)}',
        categories: expenseCategories,
        existing: _budgets,
        onSave: (limits) => _budgetService.saveBudgets(
          month: _month,
          limits: limits,
          existing: _budgets,
        ),
      ),
    );

    if (saved == true && mounted) {
      await StatusPopup.showSuccess(
        context,
        title: 'Budget Disimpan!',
        message: 'Budget untuk ${_monthLabel(_month)} berhasil disimpan.',
      );
    }
  }

  // ---------- TAB 3: NEED VS WANTS ----------

  String _topNames(Map<String, int> byCategory) {
    final entries = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (entries.isEmpty) return '-';
    return entries.take(4).map((e) => _nameOf(e.key)).join(', ');
  }

  Widget _buildNeedWantTab(MonthAnalysis a) {
    final total = a.needTotal + a.wantTotal;
    final needPct = a.needPercent;
    final wantPct = total == 0 ? 0 : 100 - needPct;

    // Budget yang sudah hampir habis (untuk tips)
    final hot = _budgetRows(a).where((r) => r.ratio >= 0.8).toList();

    String tips;
    if (total == 0) {
      tips =
          'Belum ada pengeluaran bulan ini. Catat transaksimu untuk '
          'melihat porsi kebutuhan dan keinginan.';
    } else {
      final base = wantPct > 40
          ? 'Porsi keinginanmu cukup besar ($wantPct%). Coba kurangi '
                'pengeluaran yang tidak mendesak'
          : 'Porsi keinginanmu masih kecil. Pertahankan';
      tips = hot.isEmpty
          ? '$base.'
          : '$base, dan pantau ${_nameOf(hot.first.budget.categoryId)} yang '
                'sudah ${(hot.first.ratio * 100).round()}% dari budget.';
    }

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              DonutChart(
                values: [a.needTotal.toDouble(), a.wantTotal.toDouble()],
                colors: const [_needColor, _wantColor],
                centerTitle: 'Total Pengeluaran',
                centerValue: _rupiah(total),
              ),
              const SizedBox(height: 18),
              _legendRow(_needColor, 'Kebutuhan', needPct, a.needTotal),
              const SizedBox(height: 8),
              _legendRow(_wantColor, 'Keinginan', wantPct, a.wantTotal),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _natureCard(
                color: const Color(0xFFA3B8D4),
                title: 'Kebutuhan',
                amount: a.needTotal,
                names: _topNames(a.needCategories),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _natureCard(
                color: const Color(0xFFD3C39B),
                title: 'Keinginan',
                amount: a.wantTotal,
                names: _topNames(a.wantCategories),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tips', style: _p(size: 12, weight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(tips, style: _p(size: 11)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legendRow(Color color, String label, int percent, int amount) {
    return Row(
      children: [
        _legendDot(color),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: _p(size: 12))),
        Text(
          '$percent% (${_rupiah(amount)})',
          style: _p(size: 11, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _natureCard({
    required Color color,
    required String title,
    required int amount,
    required String names,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: _p(size: 11)),
          const SizedBox(height: 6),
          Text(_rupiah(amount), style: _p(size: 16, weight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(names, style: _p(size: 10)),
        ],
      ),
    );
  }
}

// =============================================================
// Bottom sheet "Atur Budget"
// =============================================================

class _BudgetSheet extends StatefulWidget {
  final String title;
  final List<CategoryModel> categories;
  final List<BudgetModel> existing;
  final Future<void> Function(Map<String, int> limits) onSave;

  const _BudgetSheet({
    required this.title,
    required this.categories,
    required this.existing,
    required this.onSave,
  });

  @override
  State<_BudgetSheet> createState() => _BudgetSheetState();
}

class _BudgetSheetState extends State<_BudgetSheet> {
  late final Map<String, TextEditingController> _controllers;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final c in widget.categories)
        c.id: TextEditingController(text: _existingText(c.id)),
    };
  }

  String _existingText(String categoryId) {
    for (final b in widget.existing) {
      if (b.categoryId == categoryId && b.amountLimit > 0) {
        return b.amountLimit.toString();
      }
    }
    return '';
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final limits = {
        for (final e in _controllers.entries)
          e.key: int.tryParse(e.value.text.trim()) ?? 0,
      };
      await widget.onSave(limits);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      await _showError(e.message);
    } catch (e) {
      debugPrint('Gagal menyimpan budget: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      await _showError('Gagal menyimpan budget. Coba lagi.');
    }
  }

  Future<void> _showError(String message) {
    return StatusPopup.showError(
      context,
      title: 'Gagal Menyimpan',
      message: message,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: _p(size: 16, weight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(
            'Isi batas pengeluaran per kategori. Kosongkan untuk tanpa budget.',
            style: _p(size: 10.5, color: Colors.black54),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final c in widget.categories)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: _controllers[c.id],
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: c.name,
                        prefixText: 'Rp ',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
            ),
          ),
        ],
      ),
    );
  }
}
