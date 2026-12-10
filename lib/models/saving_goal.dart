import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Dokumen: saving_goal/{id}
class SavingGoal {
  final String id;
  final String userId;
  final String title;
  final int targetAmount;
  final int currentAmount;
  final DateTime? deadline;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  const SavingGoal({
    required this.id,
    required this.userId,
    required this.title,
    required this.targetAmount,
    required this.currentAmount,
    this.deadline,
    required this.createdAt,
    this.updatedAt,
    this.deletedAt,
  });

  double get progress {
    if (targetAmount <= 0) return 0;
    return (currentAmount / targetAmount).clamp(0.0, 1.0).toDouble();
  }

  bool get isCompleted => targetAmount > 0 && currentAmount >= targetAmount;

  /// ERD tidak punya kolom tanggal selesai, jadi dipakai waktu pembaruan
  /// terakhir saat target sudah tercapai.
  DateTime? get completedAt =>
      isCompleted ? (updatedAt ?? createdAt) : null;

  /// ERD tidak menyimpan ikon, jadi dipilih dari kata kunci pada judul.
  IconData get icon {
    final t = title.toLowerCase();
    if (t.contains('laptop') || t.contains('komputer')) return Icons.laptop_mac;
    if (t.contains('liburan') || t.contains('wisata') || t.contains('trip')) {
      return Icons.flight_takeoff;
    }
    if (t.contains('darurat') || t.contains('tabung')) {
      return Icons.savings_outlined;
    }
    if (t.contains('ukt') ||
        t.contains('kuliah') ||
        t.contains('sekolah') ||
        t.contains('pendidikan')) {
      return Icons.school_outlined;
    }
    if (t.contains('motor') || t.contains('mobil')) {
      return Icons.directions_car_outlined;
    }
    if (t.contains('hp') || t.contains('phone')) return Icons.smartphone;
    return Icons.flag_outlined;
  }

  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'title': title,
        'target_amount': targetAmount,
        'current_amount': currentAmount,
        'deadline': deadline == null ? null : Timestamp.fromDate(deadline!),
        'create_at': Timestamp.fromDate(createdAt),
        'update_at': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
        'delete_at': deletedAt == null ? null : Timestamp.fromDate(deletedAt!),
      };

  factory SavingGoal.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      SavingGoal.fromMap(doc.id, doc.data() ?? {});

  /// Dipisah dari [fromDoc] agar bisa diuji tanpa DocumentSnapshot.
  factory SavingGoal.fromMap(String id, Map<String, dynamic> d) {
    return SavingGoal(
      id: id,
      userId: d['user_id'] as String? ?? '',
      title: d['title'] as String? ?? 'Target Tabungan',
      targetAmount: (d['target_amount'] as num?)?.toInt() ?? 0,
      currentAmount: (d['current_amount'] as num?)?.toInt() ?? 0,
      deadline: (d['deadline'] as Timestamp?)?.toDate(),
      createdAt: (d['create_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (d['update_at'] as Timestamp?)?.toDate(),
      deletedAt: (d['delete_at'] as Timestamp?)?.toDate(),
    );
  }
}
