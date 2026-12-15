import 'dart:convert';
import 'dart:typed_data';

/// Mengubah foto profil base64 menjadi byte. Null bila kosong atau rusak.
Uint8List? decodePhoto(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  try {
    return base64Decode(raw);
  } catch (_) {
    return null;
  }
}
