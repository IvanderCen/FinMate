import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import '../repositories/auth_repository.dart';
import '../repositories/user_repository.dart';
import 'local_notification_service.dart';
import 'presence_service.dart';

/// Error yang pesannya sudah siap ditampilkan ke pengguna.
class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  AuthService({AuthRepository? auth, UserRepository? users})
    : _auth = auth ?? AuthRepository(),
      _users = users ?? UserRepository();

  final AuthRepository _auth;
  final UserRepository _users;

  Stream<User?> get authState => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// UID user yang sedang login. Melempar error bila belum login.
  String get uid {
    final user = _auth.currentUser;
    if (user == null) throw const AppException('Kamu belum login.');
    return user.uid;
  }

  Stream<AppUser?> watchCurrentUser() => _users.watchUser(uid);

  Future<void> login({required String email, required String password}) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw const AppException('Email dan password harus diisi');
    }
    try {
      await _auth.signIn(email.trim(), password);
    } on FirebaseAuthException catch (e) {
      throw AppException(_message(e));
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    if (name.trim().isEmpty || email.trim().isEmpty || password.isEmpty) {
      throw const AppException('Semua data harus diisi');
    }
    if (password != confirmPassword) {
      throw const AppException('Konfirmasi password tidak sama');
    }
    try {
      final cred = await _auth.register(email.trim(), password);
      final user = cred.user!;
      await _users.createUser(
        AppUser(
          id: user.uid,
          name: name.trim(),
          email: email.trim(),
          onboardingDone: false, // tampilkan halaman sambutan
          createdAt: DateTime.now(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      throw AppException(_message(e));
    }
  }

  /// Mengirim email berisi link reset password (halaman reset dikelola Firebase).
  /// Sengaja tidak memberi tahu apakah email terdaftar atau tidak.
  Future<void> sendPasswordReset(String email) async {
    if (email.trim().isEmpty) {
      throw const AppException('Email harus diisi');
    }
    try {
      await _auth.sendPasswordReset(email.trim());
    } on FirebaseAuthException catch (e) {
      // Email tidak terdaftar dianggap berhasil agar akun tidak bisa ditebak.
      if (e.code == 'user-not-found') return;
      throw AppException(_message(e));
    }
  }

  /// Ganti password: verifikasi password lama dulu, baru set yang baru.
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final email = _auth.currentUser?.email;
    if (email == null) throw const AppException('Kamu belum login.');
    if (oldPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) {
      throw const AppException('Semua kolom harus diisi');
    }
    if (newPassword.length < 6) {
      throw const AppException('Password baru minimal 6 karakter.');
    }
    if (newPassword != confirmPassword) {
      throw const AppException('Konfirmasi password baru tidak sama');
    }
    if (newPassword == oldPassword) {
      throw const AppException(
        'Password baru harus berbeda dari password lama.',
      );
    }
    try {
      await _auth.reauthenticate(email, oldPassword);
      await _auth.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw const AppException('Password lama salah.');
      }
      if (e.code == 'requires-recent-login') {
        throw const AppException(
          'Sesi sudah lama. Silakan login ulang lalu coba lagi.',
        );
      }
      throw AppException(_message(e));
    }
  }

  Future<void> logout() async {
    // Pengingat milik akun ini tidak boleh terus muncul setelah keluar.
    await LocalNotificationService.instance.cancelAll();
    // Tandai offline selagi masih login (aturan database butuh autentikasi).
    await PresenceService.instance.berhenti();
    await _auth.signOut();
  }

  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'user-disabled':
        return 'Akun ini dinonaktifkan.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar.';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 6 karakter).';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      default:
        return 'Terjadi kesalahan (${e.code}).';
    }
  }
}
