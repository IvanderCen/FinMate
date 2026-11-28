import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

/// Mencatat status online/offline pengguna di Realtime Database
/// (status/{uid}) untuk dashboard admin.
///
/// - Saat koneksi terputus, server otomatis menandai offline (onDisconnect).
/// - Saat aplikasi ke background, status diubah ke offline secara eksplisit.
/// Semua operasi bersifat "best effort": kegagalan tidak boleh mengganggu
/// aplikasi, jadi error ditelan.
class PresenceService {
  PresenceService._();
  static final PresenceService instance = PresenceService._();

  static const _databaseUrl =
      'https://finmate-database-default-rtdb.asia-southeast1.firebasedatabase.app';

  late final FirebaseDatabase _db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: _databaseUrl,
  );

  String? _uid;
  bool _foreground = true;
  StreamSubscription<DatabaseEvent>? _koneksi;

  DatabaseReference _ref(String uid) => _db.ref('status/$uid');

  Map<String, Object?> _data(String state) => {
    'state': state,
    'last_changed': ServerValue.timestamp,
  };

  /// Mulai mencatat status untuk [uid]. Panggil setelah pengguna login.
  void mulai(String uid) {
    if (_uid == uid) return;
    _koneksi?.cancel();
    _uid = uid;
    _foreground = true;

    // .info/connected bernilai true setiap kali (re)connect ke server.
    _koneksi = _db.ref('.info/connected').onValue.listen((event) async {
      if (event.snapshot.value != true) return;
      final u = _uid;
      if (u == null) return;
      try {
        final ref = _ref(u);
        await ref.onDisconnect().set(_data('offline'));
        if (_foreground) await ref.set(_data('online'));
      } catch (_) {}
    });
  }

  /// Aplikasi kembali ke foreground.
  Future<void> online() async {
    _foreground = true;
    final u = _uid;
    if (u == null) return;
    try {
      await _ref(u).set(_data('online'));
    } catch (_) {}
  }

  /// Aplikasi masuk ke background.
  Future<void> offline() async {
    _foreground = false;
    final u = _uid;
    if (u == null) return;
    try {
      await _ref(u).set(_data('offline'));
    } catch (_) {}
  }

  /// Hentikan pencatatan. Panggil SEBELUM logout, selagi masih terautentikasi
  /// (aturan database hanya mengizinkan penulisan oleh pemilik akun).
  Future<void> berhenti() async {
    final u = _uid;
    _koneksi?.cancel();
    _koneksi = null;
    _uid = null;
    if (u == null) return;
    try {
      final ref = _ref(u);
      await ref.set(_data('offline'));
      await ref.onDisconnect().cancel();
    } catch (_) {}
  }
}
