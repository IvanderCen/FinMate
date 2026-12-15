import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType { income, expense }

enum TransactionNature { need, want }

/// Dokumen: transaksi/{id}
///
/// `createdAt` (field `create_at`) menyimpan WAKTU TRANSAKSI yang dipilih
/// pengguna, karena ERD tidak punya kolom tanggal transaksi terpisah.
class TransactionModel {
  final String id;
  final String userId;
  final String categoryId;
  final String name;
  final TransactionType type;
  final TransactionNature? nature;
  final int amount;
  final String? note;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  const TransactionModel({
    required this.id,
    required this.userId,
    required this.categoryId,
    required this.name,
    required this.type,
    this.nature,
    required this.amount,
    this.note,
    required this.createdAt,
    this.updatedAt,
    this.deletedAt,
  });

  bool get isIncome => type == TransactionType.income;

  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'kategori_id': categoryId,
        'name': name,
        'type': type.name,
        'nature': nature?.name,
        'amount': amount,
        'note': note,
        'create_at': Timestamp.fromDate(createdAt),
        'update_at': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
        'delete_at': deletedAt == null ? null : Timestamp.fromDate(deletedAt!),
      };

  factory TransactionModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      TransactionModel.fromMap(doc.id, doc.data() ?? {});

  /// Dipisah dari [fromDoc] agar bisa diuji tanpa DocumentSnapshot.
  factory TransactionModel.fromMap(String id, Map<String, dynamic> d) {
    return TransactionModel(
      id: id,
      userId: d['user_id'] as String? ?? '',
      categoryId: d['kategori_id'] as String? ?? '',
      name: d['name'] as String? ?? '',
      type: TransactionType.values.byName(d['type'] as String? ?? 'expense'),
      nature: _natureFrom(d['nature'] as String?),
      amount: (d['amount'] as num?)?.toInt() ?? 0,
      note: d['note'] as String?,
      createdAt: (d['create_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (d['update_at'] as Timestamp?)?.toDate(),
      deletedAt: (d['delete_at'] as Timestamp?)?.toDate(),
    );
  }

  static TransactionNature? _natureFrom(String? value) {
    if (value == null) return null;
    for (final n in TransactionNature.values) {
      if (n.name == value) return n;
    }
    return null;
  }
}
