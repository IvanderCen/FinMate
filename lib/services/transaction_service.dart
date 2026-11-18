import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../repositories/transaction_repository.dart';
import 'auth_service.dart';

/// Ringkasan angka untuk kartu saldo di Beranda.
class TransactionSummary {
  final int balance; // total pemasukan - total pengeluaran
  final int monthIncome;
  final int monthExpense;

  const TransactionSummary({
    required this.balance,
    required this.monthIncome,
    required this.monthExpense,
  });
}

class TransactionService {
  TransactionService({TransactionRepository? repo, AuthService? auth})
      : _repo = repo ?? TransactionRepository(),
        _auth = auth ?? AuthService();

  final TransactionRepository _repo;
  final AuthService _auth;

  /// Batas tunggu penulisan. Saat offline, Firestore menyimpan ke cache lokal
  /// dan baru dikonfirmasi server ketika online, jadi jangan menunggu selamanya.
  static const _writeTimeout = Duration(seconds: 8);

  // GET
  Stream<List<TransactionModel>> watchTransactions() =>
      _repo.watchTransactions(_auth.uid);

  // TAMBAH
  Future<void> addTransaction({
    required TransactionType type,
    required int amount,
    required String name,
    required CategoryModel category,
    required DateTime time,
    String? note,
  }) async {
    if (amount <= 0) {
      throw const AppException('Nominal transaksi harus lebih dari 0.');
    }
    if (name.trim().isEmpty) {
      throw const AppException('Nama transaksi belum diisi.');
    }

    final trimmedNote = note?.trim();
    final tx = TransactionModel(
      id: '', // diisi Firestore
      userId: _auth.uid,
      categoryId: category.id,
      name: name.trim(),
      type: type,
      nature: type == TransactionType.expense ? category.defaultNature : null,
      amount: amount,
      note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      createdAt: time,
      updatedAt: DateTime.now(),
    );

    await _repo.add(tx).timeout(_writeTimeout, onTimeout: () {});
  }

  // HAPUS
  Future<void> deleteTransaction(String id) {
    return _repo.softDelete(id).timeout(_writeTimeout, onTimeout: () {});
  }

  /// Menghitung saldo dan total bulan ini dari daftar transaksi.
  static TransactionSummary summarize(List<TransactionModel> list) {
    final now = DateTime.now();
    var balance = 0;
    var monthIncome = 0;
    var monthExpense = 0;

    for (final t in list) {
      balance += t.isIncome ? t.amount : -t.amount;
      final sameMonth =
          t.createdAt.year == now.year && t.createdAt.month == now.month;
      if (sameMonth) {
        if (t.isIncome) {
          monthIncome += t.amount;
        } else {
          monthExpense += t.amount;
        }
      }
    }

    return TransactionSummary(
      balance: balance,
      monthIncome: monthIncome,
      monthExpense: monthExpense,
    );
  }
}
