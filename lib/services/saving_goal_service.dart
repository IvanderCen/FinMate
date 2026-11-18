import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/saving_goal.dart';
import '../repositories/saving_goal_repository.dart';
import 'auth_service.dart';
import 'notification_service.dart';

class SavingGoalService {
  SavingGoalService({
    SavingGoalRepository? repo,
    AuthService? auth,
    NotificationService? notifications,
  })  : _repo = repo ?? SavingGoalRepository(),
        _auth = auth ?? AuthService(),
        _notifications = notifications ?? NotificationService();

  final SavingGoalRepository _repo;
  final AuthService _auth;
  final NotificationService _notifications;

  static const _writeTimeout = Duration(seconds: 8);

  Stream<List<SavingGoal>> watchGoals() => _repo.watchGoals(_auth.uid);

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
