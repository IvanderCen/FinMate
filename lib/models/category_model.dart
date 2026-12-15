import 'package:cloud_firestore/cloud_firestore.dart';

import 'transaction_model.dart';

/// Dokumen: kategori/{id}
class CategoryModel {
  final String id;
  final String userId;
  final String name;
  final TransactionType type;
  final TransactionNature? defaultNature;
  final int? monthly;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  const CategoryModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    this.defaultNature,
    this.monthly,
    required this.createdAt,
    this.updatedAt,
    this.deletedAt,
  });

  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'name': name,
        'type': type.name,
        'default_nature': defaultNature?.name,
        'monthly': monthly,
        'create_at': Timestamp.fromDate(createdAt),
        'update_at': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
        'delete_at': deletedAt == null ? null : Timestamp.fromDate(deletedAt!),
      };

  factory CategoryModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      CategoryModel.fromMap(doc.id, doc.data() ?? {});

  /// Dipisah dari [fromDoc] agar bisa diuji tanpa DocumentSnapshot.
  factory CategoryModel.fromMap(String id, Map<String, dynamic> d) {
    return CategoryModel(
      id: id,
      userId: d['user_id'] as String? ?? '',
      name: d['name'] as String? ?? '',
      type: TransactionType.values.byName(d['type'] as String? ?? 'expense'),
      defaultNature: _natureFrom(d['default_nature'] as String?),
      monthly: (d['monthly'] as num?)?.toInt(),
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
