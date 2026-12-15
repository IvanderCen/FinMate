import 'package:finmate/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/env.dart';
import '../helpers/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeAuthRepository authRepo;
  late FakeUserRepository userRepo;
  late AuthService service;

  setUp(() {
    authRepo = FakeAuthRepository();
    userRepo = FakeUserRepository();
    service = AuthService(auth: authRepo, users: userRepo);
  });

  test('AppException.toString mengembalikan pesannya', () {
    expect(const AppException('halo').toString(), 'halo');
  });

  group('uid', () {
    test('mengembalikan uid pengguna yang login', () {
      expect(service.uid, 'u1');
    });

    test('melempar AppException bila belum login', () {
      final s = AuthService(
        auth: FakeAuthRepository(uid: null),
        users: userRepo,
      );
      expect(() => s.uid, throwsAppException('Kamu belum login.'));
    });
  });

  group('login', () {
    test('menolak email atau password kosong', () async {
      await expectLater(
        service.login(email: '  ', password: 'x'),
        throwsAppException('Email dan password harus diisi'),
      );
      await expectLater(
        service.login(email: 'a@b.c', password: ''),
        throwsAppException('Email dan password harus diisi'),
      );
      expect(authRepo.lastSignInEmail, isNull);
    });

    test('email dipangkas sebelum dikirim, password apa adanya', () async {
      await service.login(email: '  a@b.c ', password: ' rahasia ');
      expect(authRepo.lastSignInEmail, 'a@b.c');
      expect(authRepo.lastSignInPassword, ' rahasia ');
    });

    final errors = <String, String>{
      'invalid-email': 'Format email tidak valid.',
      'user-not-found': 'Email atau password salah.',
      'wrong-password': 'Email atau password salah.',
      'invalid-credential': 'Email atau password salah.',
      'user-disabled': 'Akun ini dinonaktifkan.',
      'too-many-requests': 'Terlalu banyak percobaan. Coba lagi nanti.',
      'network-request-failed': 'Tidak ada koneksi internet.',
      'kode-aneh': 'Terjadi kesalahan (kode-aneh).',
    };
    errors.forEach((code, message) {
      test('kode "$code" -> pesan ramah', () async {
        authRepo.signInError = FirebaseAuthException(code: code);
        await expectLater(
          service.login(email: 'a@b.c', password: 'x'),
          throwsAppException(message),
        );
      });
    });
  });

  group('register', () {
    Future<void> register({
      String name = 'Budi',
      String email = 'budi@mail.com',
      String password = 'abcdef',
      String confirm = 'abcdef',
    }) {
      return service.register(
        name: name,
        email: email,
        password: password,
        confirmPassword: confirm,
      );
    }

    test('menolak data kosong', () async {
      await expectLater(
        register(name: ' '),
        throwsAppException('Semua data harus diisi'),
      );
      await expectLater(
        register(email: ''),
        throwsAppException('Semua data harus diisi'),
      );
      await expectLater(
        register(password: '', confirm: ''),
        throwsAppException('Semua data harus diisi'),
      );
    });

    test('menolak konfirmasi password yang berbeda', () async {
      await expectLater(
        register(confirm: 'beda'),
        throwsAppException('Konfirmasi password tidak sama'),
      );
      expect(authRepo.lastRegisterEmail, isNull);
    });

    test('berhasil: membuat profil dengan onboarding belum selesai', () async {
      await register(name: '  Budi ', email: ' budi@mail.com ');
      expect(authRepo.lastRegisterEmail, 'budi@mail.com');

      final created = userRepo.created!;
      expect(created.id, 'new-uid');
      expect(created.name, 'Budi');
      expect(created.email, 'budi@mail.com');
      expect(created.onboardingDone, isFalse);
      expect(created.initialBalance, 0);
    });

    test('email sudah dipakai -> pesan ramah, profil tidak dibuat', () async {
      authRepo.registerError = FirebaseAuthException(
        code: 'email-already-in-use',
      );
      await expectLater(
        register(),
        throwsAppException('Email sudah terdaftar.'),
      );
      expect(userRepo.created, isNull);
    });

    test('password lemah', () async {
      authRepo.registerError = FirebaseAuthException(code: 'weak-password');
      await expectLater(
        register(),
        throwsAppException('Password terlalu lemah (minimal 6 karakter).'),
      );
    });
  });

  group('sendPasswordReset', () {
    test('menolak email kosong', () async {
      await expectLater(
        service.sendPasswordReset('   '),
        throwsAppException('Email harus diisi'),
      );
    });

    test('mengirim email yang sudah dipangkas', () async {
      await service.sendPasswordReset(' a@b.c ');
      expect(authRepo.lastResetEmail, 'a@b.c');
    });

    test('user-not-found dianggap berhasil (tidak membocorkan akun)', () async {
      authRepo.resetError = FirebaseAuthException(code: 'user-not-found');
      await service.sendPasswordReset('x@y.z'); // tidak melempar
    });

    test('error lain tetap dilaporkan', () async {
      authRepo.resetError = FirebaseAuthException(code: 'invalid-email');
      await expectLater(
        service.sendPasswordReset('x'),
        throwsAppException('Format email tidak valid.'),
      );
    });
  });

  group('changePassword', () {
    Future<void> change({
      String old = 'lama123',
      String baru = 'baru123',
      String konfirmasi = 'baru123',
    }) {
      return service.changePassword(
        oldPassword: old,
        newPassword: baru,
        confirmPassword: konfirmasi,
      );
    }

    test('belum login ditolak', () async {
      final s = AuthService(
        auth: FakeAuthRepository(uid: null),
        users: userRepo,
      );
      await expectLater(
        s.changePassword(
          oldPassword: 'a',
          newPassword: 'bbbbbb',
          confirmPassword: 'bbbbbb',
        ),
        throwsAppException('Kamu belum login.'),
      );
    });

    test('kolom kosong', () async {
      await expectLater(
        change(old: ''),
        throwsAppException('Semua kolom harus diisi'),
      );
      await expectLater(
        change(baru: '', konfirmasi: ''),
        throwsAppException('Semua kolom harus diisi'),
      );
    });

    test('password baru minimal 6 karakter', () async {
      await expectLater(
        change(baru: '12345', konfirmasi: '12345'),
        throwsAppException('Password baru minimal 6 karakter.'),
      );
    });

    test('konfirmasi harus sama', () async {
      await expectLater(
        change(konfirmasi: 'beda123'),
        throwsAppException('Konfirmasi password baru tidak sama'),
      );
    });

    test('password baru tidak boleh sama dengan yang lama', () async {
      await expectLater(
        change(old: 'samasama', baru: 'samasama', konfirmasi: 'samasama'),
        throwsAppException('Password baru harus berbeda dari password lama.'),
      );
      expect(authRepo.reauthEmail, isNull);
    });

    test('berhasil: verifikasi ulang dengan email akun lalu ganti', () async {
      await change();
      expect(authRepo.reauthEmail, 'u1@mail.com');
      expect(authRepo.reauthPassword, 'lama123');
      expect(authRepo.newPassword, 'baru123');
    });

    test('password lama salah', () async {
      authRepo.reauthError = FirebaseAuthException(code: 'wrong-password');
      await expectLater(change(), throwsAppException('Password lama salah.'));
      expect(authRepo.newPassword, isNull);
    });

    test('invalid-credential juga dianggap password lama salah', () async {
      authRepo.reauthError = FirebaseAuthException(code: 'invalid-credential');
      await expectLater(change(), throwsAppException('Password lama salah.'));
    });

    test('perlu login ulang', () async {
      authRepo.updatePasswordError = FirebaseAuthException(
        code: 'requires-recent-login',
      );
      await expectLater(
        change(),
        throwsAppException(
          'Sesi sudah lama. Silakan login ulang lalu coba lagi.',
        ),
      );
    });

    test('password lemah dari server memakai pesan umum', () async {
      authRepo.updatePasswordError = FirebaseAuthException(
        code: 'weak-password',
      );
      await expectLater(
        change(),
        throwsAppException('Password terlalu lemah (minimal 6 karakter).'),
      );
    });
  });

  test('logout memanggil signOut', () async {
    await service.logout();
    expect(authRepo.signedOut, isTrue);
  });
}
