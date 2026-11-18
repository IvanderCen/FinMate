import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/saving_goal.dart';
import '../repositories/saving_goal_repository.dart';
import 'auth_service.dart';
import 'balance_service.dart';
import 'notification_service.dart';

class SavingGoalService {
  SavingGoalService({
    SavingGoalRepository? repo,
    AuthService? auth,
    NotificationService? notifications,
    BalanceService? balance,
  })  : _repo = repo ?? SavingGoalRepository(),
        _auth = auth ?? AuthService(),
        _notifications = notifications ?? NotificationService(),
        _balance = balance ?? BalanceService();

  final SavingGoalRepository _repo;
  final AuthService _auth;
  final NotificationService _notifications;
  final BalanceService _balance;

  static const _writeTimeout = Duration(seconds: 8);

  Stream<List<SavingGoal>> watchGoals() => _repo.watchGoals(_auth.uid);

  static String _rupiah(int value) {
    final digits = value.abs().toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => '.',
        );
    return 'Rp $digits';
  }

  /// Uang tabungan diambil dari Saldo Tersisa, jadi tidak boleh melebihinya.
  Future<void> _ensureFunds(int needed) async {
    if (needed <= 0) return;
    final balance = await _balance.available();
    if (needed > balance) {
      throw AppException(
        balance <= 0
            ? 'Saldo kamu Rp 0, jadi belum bisa menyisihkan tabungan. '
                'Tambahkan pemasukan atau atur saldo awal dulu.'
            : 'Saldo tidak cukup. Sisa saldo ${_rupiah(balance)}, '
                'tabungan ${_rupiah(needed)}.',
      );
    }
  }

  void _validate(String title, int target, int current) {
    if (title.trim().isEmpty) {
      throw const AppException('Nama target belum diisi.');
    }
    if (target <= 0) {
      throw const AppException('Nominal target harus lebih dari 0.');
    }
    if (current < 0 || current > target) {
      throw const AppException(
        'Tabungan terkumpul tidak boleh negatif atau melebihi target.',
      );
    }
  }

  Future<void> addGoal({
    required String title,
    required int targetAmount,
    required int currentAmount,
    DateTime? deadline,
  }) async {
    _validate(title, targetAmount, currentAmount);
    await _ensureFunds(currentAmount);

    final goal = SavingGoal(
      id: _repo.newId(),
      userId: _auth.uid,
      title: title.trim(),
      targetAmount: targetAmount,
      currentAmount: currentAmount,
      deadline: deadline,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await _repo.set(goal).timeout(_writeTimeout, onTimeout: () {});

    _fireAndForget(_notifications.checkGoalProgress(
      goalId: goal.id,
      title: goal.title,
      before: 0,
      after: goal.progress,
    ));
  }

  Future<void> updateGoal(
    SavingGoal old, {
    required String title,
    required int targetAmount,
    required int currentAmount,
    DateTime? deadline,
  }) async {
    _validate(title, targetAmount, currentAmount);
    // Hanya selisih tambahan yang perlu diambil dari saldo.
    await _ensureFunds(currentAmount - old.currentAmount);

    final updated = SavingGoal(
      id: old.id,
      userId: old.userId,
      title: title.trim(),
      targetAmount: targetAmount,
      currentAmount: currentAmount,
      deadline: deadline,
      createdAt: old.createdAt,
      updatedAt: DateTime.now(),
    );

    await _repo.update(old.id, {
      'title': updated.title,
      'target_amount': updated.targetAmount,
      'current_amount': updated.currentAmount,
      'deadline': updated.toMap()['deadline'],
      'update_at': updated.toMap()['update_at'],
    }).timeout(_writeTimeout, onTimeout: () {});

    _fireAndForget(_notifications.checkGoalProgress(
      goalId: old.id,
      title: updated.title,
      before: old.progress,
      after: updated.progress,
    ));
  }

  /// Menyisihkan [amount] dari Saldo Tersisa ke target [goal].
  /// Saldo berkurang, tetapi ini BUKAN pengeluaran: tidak tercatat sebagai
  /// transaksi dan tidak memengaruhi budget.
  Future<void> addSavings(SavingGoal goal, {required int amount}) async {
    if (amount <= 0) {
      throw const AppException('Nominal tabungan harus lebih dari 0.');
    }
    final remaining = goal.targetAmount - goal.currentAmount;
    if (remaining <= 0) {
      throw const AppException('Target ini sudah tercapai.');
    }
    if (amount > remaining) {
      throw AppException(
        'Nominal melebihi sisa target (${_rupiah(remaining)}).',
      );
    }
    await _ensureFunds(amount);

    final updated = SavingGoal(
      id: goal.id,
      userId: goal.userId,
      title: goal.title,
      targetAmount: goal.targetAmount,
      currentAmount: goal.currentAmount + amount,
      deadline: goal.deadline,
      createdAt: goal.createdAt,
      updatedAt: DateTime.now(),
    );

    await _repo.update(goal.id, {
      'current_amount': updated.currentAmount,
      'update_at': updated.toMap()['update_at'],
    }).timeout(_writeTimeout, onTimeout: () {});

    _fireAndForget(_notifications.checkGoalProgress(
      goalId: goal.id,
      title: goal.title,
      before: goal.progress,
      after: updated.progress,
    ));
  }

  Future<void> deleteGoal(String id) {
    return _repo.softDelete(id).timeout(_writeTimeout, onTimeout: () {});
  }

  /// Pembuatan notifikasi tidak boleh menggagalkan penyimpanan target.
  void _fireAndForget(Future<void> task) {
    unawaited(task.catchError((Object e) {
      debugPrint('Gagal membuat notifikasi: $e');
    }));
  }
}
