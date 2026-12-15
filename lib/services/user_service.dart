import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../repositories/user_repository.dart';
import 'auth_service.dart';
import 'balance_service.dart';

class UserService {
  UserService({
    UserRepository? repo,
    AuthService? auth,
    BalanceService? balance,
  }) : _repo = repo ?? UserRepository(),
       _auth = auth ?? AuthService(),
       _balance = balance ?? BalanceService();

  final UserRepository _repo;
  final AuthService _auth;
  final BalanceService _balance;

  static const _writeTimeout = Duration(seconds: 8);

  /// Dari halaman sambutan: simpan saldo awal lalu tandai selesai.
  Future<void> completeOnboarding({required int initialBalance}) async {
    if (initialBalance < 0) {
      throw const AppException('Saldo awal tidak boleh negatif.');
    }
    await _repo
        .merge(_auth.uid, {
          'initial_balance': initialBalance,
          'onboarding_done': true,
          'updated_at': Timestamp.now(),
        })
        .timeout(_writeTimeout, onTimeout: () {});
  }

  /// Dari halaman sambutan: lewati, saldo awal tetap 0 dan bisa diatur nanti.
  Future<void> skipOnboarding() async {
    await _repo
        .merge(_auth.uid, {
          'onboarding_done': true,
          'updated_at': Timestamp.now(),
        })
        .timeout(_writeTimeout, onTimeout: () {});
  }

  /// Mengubah saldo awal dari Beranda. Ditolak bila saldo tersisa menjadi
  /// negatif (uang itu sudah terpakai transaksi atau disisihkan ke target).
  Future<void> updateInitialBalance(int value) async {
    if (value < 0) {
      throw const AppException('Saldo awal tidak boleh negatif.');
    }
    final resulting = await _balance.available(initialBalance: value);
    if (resulting < 0) {
      throw const AppException(
        'Saldo awal terlalu kecil: pengeluaran dan tabungan yang sudah '
        'tercatat akan membuat saldo menjadi negatif.',
      );
    }
    await _repo
        .merge(_auth.uid, {
          'initial_balance': value,
          'updated_at': Timestamp.now(),
        })
        .timeout(_writeTimeout, onTimeout: () {});
  }
}
