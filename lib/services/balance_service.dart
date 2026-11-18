import '../models/saving_goal.dart';
import '../models/transaction_model.dart';
import '../repositories/saving_goal_repository.dart';
import '../repositories/transaction_repository.dart';
import '../repositories/user_repository.dart';
import 'auth_service.dart';

/// Satu-satunya tempat rumus saldo, supaya Beranda, validasi transaksi, dan
/// validasi tabungan selalu memakai angka yang sama.
///
///   Saldo Tersisa = saldo awal + total pemasukan - total pengeluaran
///                   - uang yang sudah disisihkan ke target tabungan
class BalanceService {
  BalanceService({
    TransactionRepository? transactions,
    UserRepository? users,
    SavingGoalRepository? goals,
    AuthService? auth,
  })  : _transactions = transactions ?? TransactionRepository(),
        _users = users ?? UserRepository(),
        _goals = goals ?? SavingGoalRepository(),
        _auth = auth ?? AuthService();

  final TransactionRepository _transactions;
  final UserRepository _users;
  final SavingGoalRepository _goals;
  final AuthService _auth;

  static int compute({
    required int initialBalance,
    required Iterable<TransactionModel> transactions,
    required Iterable<SavingGoal> goals,
  }) {
    var balance = initialBalance;
    for (final t in transactions) {
      balance += t.isIncome ? t.amount : -t.amount;
    }
    for (final g in goals) {
      balance -= g.currentAmount;
    }
    return balance;
  }

  /// Saldo yang bisa dipakai saat ini. [initialBalance] dipakai untuk menguji
  /// "bagaimana kalau saldo awal diubah menjadi sekian".
  Future<int> available({int? initialBalance}) async {
    final uid = _auth.uid;
    final txs = await _transactions.getActive(uid);
    final goals = await _goals.getActive(uid);
    final initial =
        initialBalance ?? (await _users.getUser(uid))?.initialBalance ?? 0;
    return compute(initialBalance: initial, transactions: txs, goals: goals);
  }
}
