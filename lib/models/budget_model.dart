import 'package:cloud_firestore/cloud_firestore.dart';

/// Dokumen: budget/{categoryId}_{periodMonth}
/// Satu dokumen = batas pengeluaran satu kategori pada satu bulan.
class BudgetModel {
  final String id;
  final String userId;
  final String categoryId;
  final int amountLimit;
  final String periodMonth; // format 'yyyy-MM', contoh '2026-10'
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  const BudgetModel({
    required this.id,
    required this.userId,
    required this.categoryId,
    required this.amountLimit,
    required this.periodMonth,
    required this.createdAt,
    this.updatedAt,
    this.deletedAt,
  });

  /// '2026-10' dari tanggal mana pun di bulan tersebut.
  static String periodOf(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  /// ID deterministik: satu kategori hanya punya satu budget per bulan.
  static String idFor(String categoryId, String periodMonth) =>
      '${categoryId}_$periodMonth';

  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'kategori_id': categoryId,
        'amount_limit': amountLimit,
        'period_month': periodMonth,
        'create_at': Timestamp.fromDate(createdAt),
        'update_at': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
        'delete_at': deletedAt == null ? null : Timestamp.fromDate(deletedAt!),
      };

  factory BudgetModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      BudgetModel.fromMap(doc.id, doc.data() ?? {});

  /// Dipisah dari [fromDoc] agar bisa diuji tanpa DocumentSnapshot.
  factory BudgetModel.fromMap(String id, Map<String, dynamic> d) {
    return BudgetModel(
      id: id,
      userId: d['user_id'] as String? ?? '',
      categoryId: d['kategori_id'] as String? ?? '',
      amountLimit: (d['amount_limit'] as num?)?.toInt() ?? 0,
      periodMonth: d['period_month'] as String? ?? '',
      createdAt: (d['create_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (d['update_at'] as Timestamp?)?.toDate(),
      deletedAt: (d['delete_at'] as Timestamp?)?.toDate(),
    );
  }
}
