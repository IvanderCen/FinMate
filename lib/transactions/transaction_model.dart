enum TransactionType { income, expense }

enum TransactionNature { need, want }

enum SyncStatus { pending, synced, conflict }

class TransactionModel {
  final String id;
  final String userId;
  final String categoryId;
  final String? deviceId;
  final String name;
  final TransactionType type;
  final TransactionNature? nature;
  final int amount;
  final String? note;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;
  final SyncStatus syncStatus;

  const TransactionModel({
    required this.id,
    required this.userId,
    required this.categoryId,
    this.deviceId,
    required this.name,
    required this.type,
    this.nature,
    required this.amount,
    this.note,
    required this.createdAt,
    this.updatedAt,
    this.deletedAt,
    required this.syncStatus,
  });
}
