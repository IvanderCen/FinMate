import 'package:cloud_firestore/cloud_firestore.dart';

/// Nilai kolom `type` pada dokumen notifikasi.
class NotificationType {
  static const budget = 'budget';
  static const goal = 'goal';
  static const reminder = 'reminder';
}

/// Dokumen: notifikasi/{id}
/// ERD tidak punya kolom "sudah dibaca"; status baca disimpan lokal di
/// perangkat sebagai penanda waktu terakhir dibaca.
class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String message;
  final String type;
  final DateTime date;

  const NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    required this.date,
  });

  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'title': title,
        'message': message,
        'type': type,
        'date': Timestamp.fromDate(date),
      };

  factory NotificationModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      NotificationModel.fromMap(doc.id, doc.data() ?? {});

  /// Dipisah dari [fromDoc] agar bisa diuji tanpa DocumentSnapshot.
  factory NotificationModel.fromMap(String id, Map<String, dynamic> d) {
    return NotificationModel(
      id: id,
      userId: d['user_id'] as String? ?? '',
      title: d['title'] as String? ?? '',
      message: d['message'] as String? ?? '',
      type: d['type'] as String? ?? '',
      date: (d['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
