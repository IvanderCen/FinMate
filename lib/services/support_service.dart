import 'package:cloud_firestore/cloud_firestore.dart';

import 'auth_service.dart';

/// Mengirim formulir pengaduan ("Hubungi Kami") ke koleksi `pengaduan`.
class SupportService {
  Future<void> kirimPengaduan({
    required String nama,
    required String email,
    required String kategori,
    required String deskripsi,
  }) async {
    if (nama.trim().isEmpty ||
        email.trim().isEmpty ||
        deskripsi.trim().isEmpty) {
      throw const AppException('Nama, email, dan deskripsi harus diisi');
    }
    final uid = AuthService().uid;
    try {
      await FirebaseFirestore.instance.collection('pengaduan').add({
        'user_id': uid,
        'nama': nama.trim(),
        'email': email.trim(),
        'kategori': kategori,
        'deskripsi': deskripsi.trim(),
        'created_at': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      throw const AppException('Gagal mengirim pesan. Coba lagi nanti.');
    }
  }
}
