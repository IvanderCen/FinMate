import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

/// Koleksi `users`, ID dokumen = UID Firebase Auth.
class UserRepository {
  UserRepository({FirebaseFirestore? firestore})
    : _col = (firestore ?? FirebaseFirestore.instance).collection('users');

  final CollectionReference<Map<String, dynamic>> _col;

  // Dicatat static karena UserRepository dibuat di banyak tempat.
  static DateTime? _terakhirTouch;
  static String? _uidTerakhirTouch;

  Future<void> createUser(AppUser user) => _col.doc(user.id).set(user.toMap());

  Stream<AppUser?> watchUser(String uid) {
    return _col
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);
  }

  Future<AppUser?> getUser(String uid) async {
    final doc = await _col.doc(uid).get();
    return doc.exists ? AppUser.fromDoc(doc) : null;
  }

  /// Memperbarui sebagian field (merge), dokumen dibuat bila belum ada.
  Future<void> merge(String uid, Map<String, dynamic> data) {
    return _col.doc(uid).set(data, SetOptions(merge: true));
  }

  /// Mencatat aktivitas terakhir pengguna di field `last_active_at`.
  /// Dipakai dashboard admin untuk menentukan pengguna tidak aktif.
  /// Ditulis paling sering sekali per [jeda] agar hemat penulisan.
  /// Memakai update (bukan set) supaya tidak membuat dokumen baru bila
  /// dokumen user belum ada.
  Future<void> touchLastActive(
    String uid, {
    Duration jeda = const Duration(minutes: 5),
  }) async {
    final sekarang = DateTime.now();
    final terakhir = _terakhirTouch;
    if (_uidTerakhirTouch == uid &&
        terakhir != null &&
        sekarang.difference(terakhir) < jeda) {
      return;
    }
    _terakhirTouch = sekarang;
    _uidTerakhirTouch = uid;
    try {
      await _col.doc(uid).update({
        'last_active_at': FieldValue.serverTimestamp(),
      });
    } on Exception {
      // Dokumen belum ada atau sedang offline: bukan hal kritis, coba lagi
      // pada kesempatan berikutnya.
      _terakhirTouch = null;
    }
  }
}
