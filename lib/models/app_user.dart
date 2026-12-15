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

  /// Saldo awal yang diisi pengguna (0 bila belum diatur).
  final int initialBalance;

  /// false = pengguna baru yang belum melihat halaman sambutan.
  /// Dokumen lama (tanpa field ini) dianggap sudah selesai, jadi akun yang
  /// sudah ada tidak tiba-tiba diarahkan ke halaman sambutan.
  final bool onboardingDone;

  final DateTime createdAt;
  final DateTime? updatedAt;

  const AppUser({
    required this.id,
    this.profil,
    required this.name,
    required this.email,
    this.monthly,
    this.wantLimit = false,
    this.initialBalance = 0,
    this.onboardingDone = true,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'profil': profil,
        'name': name,
        'email': email,
        'monthly': monthly,
        'want_limit': wantLimit,
        'initial_balance': initialBalance,
        'onboarding_done': onboardingDone,
        'create_at': Timestamp.fromDate(createdAt),
        'updated_at':
            updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
      };

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      AppUser.fromMap(doc.id, doc.data() ?? {});

  /// Dipisah dari [fromDoc] agar bisa diuji tanpa DocumentSnapshot.
  factory AppUser.fromMap(String id, Map<String, dynamic> d) {
    return AppUser(
      id: id,
      profil: d['profil'] as String?,
      name: d['name'] as String? ?? '',
      email: d['email'] as String? ?? '',
      monthly: (d['monthly'] as num?)?.toInt(),
      wantLimit: d['want_limit'] as bool? ?? false,
      initialBalance: (d['initial_balance'] as num?)?.toInt() ?? 0,
      onboardingDone: d['onboarding_done'] as bool? ?? true,
      createdAt: (d['create_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (d['updated_at'] as Timestamp?)?.toDate(),
    );
  }
}
