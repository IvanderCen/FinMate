import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/saving_goal.dart';
import '../models/saving_log.dart';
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
  }) : _repo = repo ?? SavingGoalRepository(),
       _auth = auth ?? AuthService(),
       _notifications = notifications ?? NotificationService(),
       _balance = balance ?? BalanceService();

  final SavingGoalRepository _repo;
  final AuthService _auth;
  final NotificationService _notifications;
  final BalanceService _balance;

  static const _writeTimeout = Duration(seconds: 8);

  Stream<List<SavingGoal>> watchGoals() => _repo.watchGoals(_auth.uid);

  Stream<List<SavingLog>> watchLogs() => _repo.watchLogs(_auth.uid);

  SavingLog _makeLog({
    required String goalId,
    required String goalTitle,
    required SavingLogKind kind,
    required int amount,
    required int savedAfter,
  }) {
    return SavingLog(
      id: '',
      userId: _auth.uid,
      goalId: goalId,
      goalTitle: goalTitle,
      kind: kind,
      amount: amount,
      savedAfter: savedAfter,
      createdAt: DateTime.now(),
    );
  }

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

    final log = currentAmount > 0
        ? _makeLog(
            goalId: goal.id,
            goalTitle: goal.title,
            kind: SavingLogKind.initial,
            amount: currentAmount,
            savedAfter: currentAmount,
          )
        : null;
    await _repo.setWithLog(goal, log).timeout(_writeTimeout, onTimeout: () {});

    _fireAndForget(
      _notifications.checkGoalProgress(
        goalId: goal.id,
        title: goal.title,
        before: 0,
        after: goal.progress,
      ),
    );
  }

  Future<void> updateGoal(
    SavingGoal old, {
    required String title,
    required int targetAmount,
    required int currentAmount,
    DateTime? deadline,
  }) async {
    _validate(title, targetAmount, currentAmount);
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

    final delta = currentAmount - old.currentAmount;
    final log = delta != 0
        ? _makeLog(
            goalId: old.id,
            goalTitle: updated.title,
            kind: SavingLogKind.adjustment,
            amount: delta,
            savedAfter: currentAmount,
          )
        : null;

    await _repo
        .updateWithLog(old.id, {
          'title': updated.title,
          'target_amount': updated.targetAmount,
          'current_amount': updated.currentAmount,
          'deadline': updated.toMap()['deadline'],
          'update_at': updated.toMap()['update_at'],
        }, log)
        .timeout(_writeTimeout, onTimeout: () {});

    _fireAndForget(
      _notifications.checkGoalProgress(
        goalId: old.id,
        title: updated.title,
        before: old.progress,
        after: updated.progress,
      ),
    );
  }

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

    await _repo
        .updateWithLog(
          goal.id,
          {
            'current_amount': updated.currentAmount,
            'update_at': updated.toMap()['update_at'],
          },
          _makeLog(
            goalId: goal.id,
            goalTitle: goal.title,
            kind: SavingLogKind.deposit,
            amount: amount,
            savedAfter: updated.currentAmount,
          ),
        )
        .timeout(_writeTimeout, onTimeout: () {});

    _fireAndForget(
      _notifications.checkGoalProgress(
        goalId: goal.id,
        title: goal.title,
        before: goal.progress,
        after: updated.progress,
      ),
    );
  }

  Future<void> deleteGoal(SavingGoal goal) {
    final log = goal.currentAmount > 0
        ? _makeLog(
            goalId: goal.id,
            goalTitle: goal.title,
            kind: SavingLogKind.release,
            amount: -goal.currentAmount,
            savedAfter: 0,
          )
        : null;
    return _repo
        .softDeleteWithLog(goal.id, log)
        .timeout(_writeTimeout, onTimeout: () {});
  }

  void _fireAndForget(Future<void> task) {
    unawaited(
      task.catchError((Object e) {
        debugPrint('Gagal membuat notifikasi: $e');
      }),
    );
  }
}
