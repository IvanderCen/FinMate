import 'package:cloud_firestore/cloud_firestore.dart';

enum SavingLogKind {
  initial,
  deposit,
  adjustment, 
  release, 
}


class SavingLog {
  final String id;
  final String userId;
  final String goalId;
  final String goalTitle; 
  final SavingLogKind kind;
  final int amount;
  final int savedAfter; 
  final DateTime createdAt;

  const SavingLog({
    required this.id,
    required this.userId,
    required this.goalId,
    required this.goalTitle,
    required this.kind,
    required this.amount,
    required this.savedAfter,
    required this.createdAt,
  });

  bool get toGoal => amount > 0;

  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'goal_id': goalId,
        'goal_title': goalTitle,
        'kind': kind.name,
        'amount': amount,
        'saved_after': savedAfter,
        'create_at': Timestamp.fromDate(createdAt),
      };

  factory SavingLog.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      SavingLog.fromMap(doc.id, doc.data() ?? {});

  /// Dipisah dari [fromDoc] agar bisa diuji tanpa DocumentSnapshot.
  factory SavingLog.fromMap(String id, Map<String, dynamic> d) {
    final kindName = d['kind'] as String?;
    var kind = SavingLogKind.deposit;
    for (final k in SavingLogKind.values) {
      if (k.name == kindName) kind = k;
    }
    return SavingLog(
      id: id,
      userId: d['user_id'] as String? ?? '',
      goalId: d['goal_id'] as String? ?? '',
      goalTitle: d['goal_title'] as String? ?? 'Target Tabungan',
      kind: kind,
      amount: (d['amount'] as num?)?.toInt() ?? 0,
      savedAfter: (d['saved_after'] as num?)?.toInt() ?? 0,
      createdAt: (d['create_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
