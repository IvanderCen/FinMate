import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../services/auth_service.dart';
import '../services/category_service.dart';
import '../services/transaction_service.dart';
import '../widgets/status_popup.dart';

class TambahTransaksi extends StatefulWidget {
  final TransactionModel? existing;

  const TambahTransaksi({
    super.key,
    this.existing,
    this.categoryService,
    this.transactionService,
  });

  /// Opsional: dipakai test untuk menyuntikkan service palsu.
  final CategoryService? categoryService;
  final TransactionService? transactionService;

  @override
  State<TambahTransaksi> createState() => _TambahTransaksiState();
}

class _TambahTransaksiState extends State<TambahTransaksi> {
  static const Color navy = Color(0xFF153354);
  static const Color background = Color(0xFFF1F6FA);
  static const Color selectedBlue = Color(0xFF2D659B);

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  TransactionType _type = TransactionType.income;

  late final CategoryService _categoryService =
      widget.categoryService ?? CategoryService();
  late final TransactionService _transactionService =
      widget.transactionService ?? TransactionService();
  StreamSubscription<List<CategoryModel>>? _categorySub;
  List<CategoryModel> _allCategories = [];
  bool _saving = false;

  String? _selectedCategory; // ID kategori
  TransactionNature? _nature; // kebutuhan / keinginan (khusus pengeluaran)
  late DateTime _transactionTime;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e == null) {
      _transactionTime = DateTime.now();
    } else {
      _type = e.type;
      _amountController.text = e.amount.toString();
      _nameController.text = e.name;
      _noteController.text = e.note ?? '';
      _selectedCategory = e.categoryId;
      _nature = e.nature;
      _transactionTime = e.createdAt;
    }
    _categorySub = _categoryService.watchCategories().listen((data) {
      if (!mounted) return;
      setState(() => _allCategories = data);
    }, onError: (Object e) => debugPrint('Gagal memuat kategori: $e'));
  }

  @override
  void dispose() {
    _categorySub?.cancel();
    _amountController.dispose();
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<CategoryModel> get _categories {
    final list = _allCategories.where((c) => c.type == _type).toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  String get _typeLabel {
    return _type == TransactionType.income ? 'Pemasukan' : 'Pengeluaran';
  }

  String get _formattedTime {
    final day = _transactionTime.day.toString().padLeft(2, '0');
    final month = _transactionTime.month.toString().padLeft(2, '0');
    final year = _transactionTime.year;
    final hour = _transactionTime.hour.toString().padLeft(2, '0');
    final minute = _transactionTime.minute.toString().padLeft(2, '0');

    return '$hour:$minute  $day/$month/$year';
  }

  String get _formattedAmount {
    final amount = int.tryParse(_amountController.text) ?? 0;

    if (amount == 0) return 'Rp0';

    final formatted = amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp$formatted';
  }

  // Mengubah jenis transaksi
  void _changeType(TransactionType type) {
    setState(() {
      _type = type;
      _selectedCategory = null;
      _nature = null;
    });
  }

  // Mengisi nominal transaksi
  Future<void> _editAmount() async {
    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return _AmountDialog(
          initial: int.tryParse(_amountController.text) ?? 0,
        );
      },
    );

    if (!mounted || result == null) return;

    setState(() {
      _amountController.text = result.toString();
    });
  }

  // Memilih tanggal dan jam transaksi
  Future<void> _selectTransactionTime() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _transactionTime,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (selectedDate == null || !mounted) return;

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_transactionTime),
    );

    if (selectedTime == null || !mounted) return;

    setState(() {
      _transactionTime = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        selectedTime.hour,
        selectedTime.minute,
      );
    });
  }

  // Validasi lalu simpan ke Firestore
  Future<void> _saveTransaction() async {
    if (_saving) return;

    final amount = int.tryParse(_amountController.text) ?? 0;
    CategoryModel? category;
    for (final c in _allCategories) {
      if (c.id == _selectedCategory) category = c;
    }

    if (amount <= 0) {
      await StatusPopup.showError(
        context,
        title: 'Input Tidak Valid',
        message: 'Nominal transaksi harus lebih dari 0.',
      );
      return;
    }
    if (_nameController.text.trim().isEmpty) {
      await StatusPopup.showError(
        context,
        title: 'Input Tidak Valid',
        message: 'Nama transaksi belum diisi.',
      );
      return;
    }
    if (category == null) {
      await StatusPopup.showError(
        context,
        title: 'Kategori Kosong',
        message: 'Silakan pilih kategori transaksi.',
      );
      return;
    }
    if (_type == TransactionType.expense && _nature == null) {
      await StatusPopup.showError(
        context,
        title: 'Jenis Belum Dipilih',
        message: 'Pilih jenis pengeluaran: kebutuhan atau keinginan.',
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final existing = widget.existing;
      final txName = _nameController.text.trim();
      if (existing == null) {
        await _transactionService.addTransaction(
          type: _type,
          amount: amount,
          name: txName,
          category: category,
          time: _transactionTime,
          note: _noteController.text,
          nature: _nature,
        );
      } else {
        await _transactionService.updateTransaction(
          existing,
          amount: amount,
          name: txName,
          category: category,
          time: _transactionTime,
          note: _noteController.text,
          nature: _nature,
        );
      }
      if (!mounted) return;
      await StatusPopup.showSuccess(
        context,
        title: _isEdit ? 'Transaksi Diperbarui!' : '$_typeLabel Tersimpan!',
        message: _isEdit
            ? '$_typeLabel "$txName" ($_formattedAmount) berhasil diperbarui.'
            : '$_typeLabel "$txName" sebesar $_formattedAmount berhasil disimpan.',
      );
      if (!mounted) return;
      Navigator.pop(context);
    } on AppException catch (e) {
      if (!mounted) return;
      await StatusPopup.showError(
        context,
        title: _isEdit ? 'Gagal Memperbarui' : 'Gagal Menyimpan',
        message: e.message,
      );
    } catch (e) {
      debugPrint('Gagal menyimpan transaksi: $e');
      if (!mounted) return;
      await StatusPopup.showError(
        context,
        title: _isEdit ? 'Gagal Memperbarui' : 'Gagal Menyimpan',
        message: 'Gagal menyimpan transaksi. Coba lagi.',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // Field dengan label di bagian atas
  Widget _buildField({
    required String label,
    required Widget child,
    bool optional = false,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border.all(color: navy, width: 1),
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: child,
        ),
        Positioned(
          left: 18,
          top: -10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            color: background,
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.inter(fontSize: 14, color: navy),
                children: [
                  TextSpan(text: label),
                  if (optional)
                    const TextSpan(
                      text: ' (Opsional)',
                      style: TextStyle(fontSize: 11),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Input teks
  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    String? hint,
    bool optional = false,
    int maxLines = 1,
  }) {
    return _buildField(
      label: label,
      optional: optional,
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: GoogleFonts.inter(fontSize: 14, color: navy),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: GoogleFonts.inter(
            color: Colors.grey.shade400,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  // Pilihan Kebutuhan / Keinginan (khusus pengeluaran)
  Widget _buildNatureSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField(
          label: 'Jenis Pengeluaran',
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                _buildNatureChip('Kebutuhan', TransactionNature.need),
                const SizedBox(width: 10),
                _buildNatureChip('Keinginan', TransactionNature.want),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 18),
          child: Text(
            'Terisi otomatis dari kategori, bisa kamu ubah.',
            style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade600),
          ),
        ),
      ],
    );
  }

  Widget _buildNatureChip(String label, TransactionNature value) {
    final isSelected = _nature == value;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _nature = value),
        child: Container(
          height: 36,
          decoration: BoxDecoration(
            color: isSelected ? selectedBlue : Colors.white,
            border: Border.all(
              color: isSelected ? selectedBlue : Colors.grey.shade400,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isSelected ? Colors.white : navy,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeButton({
    required String label,
    required TransactionType type,
  }) {
    final isSelected = _type == type;

    return Expanded(
      child: GestureDetector(
        // Jenis tidak bisa diubah saat mengedit transaksi.
        onTap: _isEdit ? null : () => _changeType(type),
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            color: isSelected ? selectedBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.inter(
              color: isSelected ? Colors.white : navy,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(26, 12, 26, 30),
          child: Column(
            children: [
              // HEADER
              SizedBox(
                height: 55,
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        color: navy,
                        size: 22,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        _isEdit ? 'Edit Transaksi' : 'Tambah Transaksi',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          color: navy,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // PILIH JENIS TRANSAKSI
              Container(
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: [
                    _buildTypeButton(
                      label: 'Pengeluaran',
                      type: TransactionType.expense,
                    ),
                    _buildTypeButton(
                      label: 'Pemasukan',
                      type: TransactionType.income,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 43),

              // NOMINAL
              Text(
                'Nominal',
                style: GoogleFonts.inter(
                  color: navy,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),

              GestureDetector(
                onTap: _editAmount,
                child: Text(
                  _formattedAmount,
                  style: GoogleFonts.inter(
                    color: navy,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              Text(
                'Ketuk untuk mengubah',
                style: GoogleFonts.inter(color: navy, fontSize: 10),
              ),

              const SizedBox(height: 38),

              // NAMA TRANSAKSI
              _buildTextField(
                label: 'Nama',
                controller: _nameController,
                hint: 'Masukkan nama transaksi',
              ),

              const SizedBox(height: 22),

              // KATEGORI
              _buildField(
                label: 'Kategori',
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _categories.any((c) => c.id == _selectedCategory)
                        ? _selectedCategory
                        : null,
                    isExpanded: true,
                    hint: Text(
                      'Pilih kategori',
                      style: GoogleFonts.inter(color: navy, fontSize: 14),
                    ),
                    icon: const Icon(Icons.arrow_drop_down, color: navy),
                    items: _categories.map((category) {
                      return DropdownMenuItem<String>(
                        value: category.id,
                        child: Text(
                          category.name,
                          style: GoogleFonts.inter(color: navy, fontSize: 14),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedCategory = value;
                        if (_type == TransactionType.expense) {
                          for (final c in _allCategories) {
                            if (c.id == value) _nature = c.defaultNature;
                          }
                        }
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // KEBUTUHAN / KEINGINAN
              if (_type == TransactionType.expense) ...[
                _buildNatureSelector(),
                const SizedBox(height: 22),
              ],

              // WAKTU MANUAL
              GestureDetector(
                onTap: _selectTransactionTime,
                child: _buildField(
                  label: 'Waktu',
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _formattedTime,
                          style: GoogleFonts.inter(color: navy, fontSize: 14),
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down, color: navy),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // CATATAN
              _buildTextField(
                label: 'Catatan',
                controller: _noteController,
                hint: 'Masukkan catatan transaksi...',
                optional: true,
                maxLines: 2,
              ),

              const SizedBox(height: 30),

              // TOMBOL SIMPAN
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _saving ? null : _saveTransaction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    _saving
                        ? 'Menyimpan...'
                        : (_isEdit ? 'Simpan Perubahan' : 'Simpan $_typeLabel'),
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Dialog nominal dengan controller yang dikelola secara terpisah
class _AmountDialog extends StatefulWidget {
  const _AmountDialog({this.initial = 0});

  final int initial;

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  static const Color navy = Color(0xFF153354);

  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initial > 0 ? widget.initial.toString() : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final amount = int.tryParse(
      _controller.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );

    Navigator.pop(context, amount ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Masukkan Nominal',
        style: GoogleFonts.inter(color: navy, fontWeight: FontWeight.bold),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          prefixText: 'Rp ',
          hintText: 'Contoh: 25000',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: navy,
            foregroundColor: Colors.white,
          ),
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
