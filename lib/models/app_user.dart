import 'package:cloud_firestore/cloud_firestore.dart';

/// Dokumen: users/{uid}
/// ID dokumen = UID Firebase Auth. Password TIDAK disimpan di Firestore
/// (dikelola Firebase Auth), jadi field `password` di ERD tidak dipakai.
class AppUser {
  final String id;
  final String? profil;
  final String name;
  final String email;
  final int? monthly;
  final bool wantLimit;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const AppUser({
    required this.id,
    this.profil,
    required this.name,
    required this.email,
    this.monthly,
    this.wantLimit = false,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'profil': profil,
        'name': name,
        'email': email,
        'monthly': monthly,
        'want_limit': wantLimit,
        'create_at': Timestamp.fromDate(createdAt),
        'updated_at':
            updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
      };

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return AppUser(
      id: doc.id,
      profil: d['profil'] as String?,
      name: d['name'] as String? ?? '',
      email: d['email'] as String? ?? '',
      monthly: (d['monthly'] as num?)?.toInt(),
      wantLimit: d['want_limit'] as bool? ?? false,
      createdAt: (d['create_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (d['updated_at'] as Timestamp?)?.toDate(),
    );
  }
}
