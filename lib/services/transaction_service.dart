import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../repositories/transaction_repository.dart';
import 'auth_service.dart';
import 'balance_service.dart';
import 'notification_service.dart';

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
  TransactionService({
    TransactionRepository? repo,
    AuthService? auth,
    NotificationService? notifications,
    BalanceService? balance,
  })  : _repo = repo ?? TransactionRepository(),
        _auth = auth ?? AuthService(),
        _notifications = notifications ?? NotificationService(),
        _balance = balance ?? BalanceService();

  final TransactionRepository _repo;
  final AuthService _auth;
  final NotificationService _notifications;
  final BalanceService _balance;

  /// Batas tunggu penulisan. Saat offline, Firestore menyimpan ke cache lokal
  /// dan baru dikonfirmasi server ketika online, jadi jangan menunggu selamanya.
  static const _writeTimeout = Duration(seconds: 8);

  static String _rupiah(int value) {
    final digits = value.abs().toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => '.',
        );
    return 'Rp $digits';
  }

  /// Saldo tersisa: saldo awal + pemasukan - pengeluaran - tabungan target.
  Future<int> currentBalance() => _balance.available();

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

    // Saldo tidak boleh menjadi negatif: tolak pengeluaran yang melebihi saldo.
    if (type == TransactionType.expense) {
      final balance = await currentBalance();
      if (amount > balance) {
        throw AppException(
          balance <= 0
              ? 'Saldo kamu Rp 0, jadi pengeluaran belum bisa dicatat. '
                  'Tambahkan pemasukan dulu.'
              : 'Saldo tidak cukup. Sisa saldo ${_rupiah(balance)}, '
                  'pengeluaran ${_rupiah(amount)}.',
        );
      }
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

    // Cek pemakaian budget di latar belakang; kegagalannya tidak boleh
    // menggagalkan penyimpanan transaksi.
    if (type == TransactionType.expense) {
      unawaited(
        _notifications
            .checkBudgetAfterExpense(
              categoryId: category.id,
              categoryName: category.name,
              when: time,
            )
            .catchError((Object e) {
          debugPrint('Gagal membuat notifikasi budget: $e');
        }),
      );
    }
  }

  // HAPUS
  Future<void> deleteTransaction(TransactionModel t) async {
    // Menghapus pemasukan sama dengan mengurangi saldo. Tolak bila itu
    // membuat saldo negatif (pengeluaran sudah memakai uang tersebut).
    if (t.isIncome) {
      final balance = await currentBalance();
      if (balance - t.amount < 0) {
        throw AppException(
          'Pemasukan ini tidak bisa dihapus karena saldo akan menjadi '
          'negatif (saldo ${_rupiah(balance)}, pemasukan ${_rupiah(t.amount)}). '
          'Hapus pengeluaran terkait terlebih dahulu.',
        );
      }
    }
    await _repo.softDelete(t.id).timeout(_writeTimeout, onTimeout: () {});
  }

  /// Menghitung saldo dan total bulan ini dari daftar transaksi.
  /// [initialBalance] = saldo awal pengguna, [savedInGoals] = total uang yang
  /// sudah disisihkan ke target tabungan (mengurangi saldo tersisa, tetapi
  /// bukan pengeluaran sehingga tidak masuk total pengeluaran bulan ini).
  static TransactionSummary summarize(
    List<TransactionModel> list, {
    int initialBalance = 0,
    int savedInGoals = 0,
  }) {
    final now = DateTime.now();
    var balance = initialBalance - savedInGoals;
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
