import 'package:finmate/models/category_model.dart';
import 'package:finmate/models/saving_goal.dart';
import 'package:finmate/models/transaction_model.dart';

TransactionModel tx({
  String id = 't1',
  TransactionType type = TransactionType.expense,
  int amount = 10000,
  String categoryId = 'c1',
  TransactionNature? nature,
  DateTime? at,
  String name = 'Transaksi',
}) {
  return TransactionModel(
    id: id,
    userId: 'u1',
    categoryId: categoryId,
    name: name,
    type: type,
    nature: nature,
    amount: amount,
    createdAt: at ?? DateTime(2026, 10, 15),
  );
}

SavingGoal goal({
  String id = 'g1',
  String title = 'Laptop',
  int target = 1000000,
  int current = 0,
  DateTime? updatedAt,
  DateTime? createdAt,
}) {
  return SavingGoal(
    id: id,
    userId: 'u1',
    title: title,
    targetAmount: target,
    currentAmount: current,
    createdAt: createdAt ?? DateTime(2026, 1, 1),
    updatedAt: updatedAt,
  );
}

CategoryModel category({
  String id = 'c1',
  String name = 'Makanan',
  TransactionType type = TransactionType.expense,
  TransactionNature? nature = TransactionNature.need,
}) {
  return CategoryModel(
    id: id,
    userId: 'u1',
    name: name,
    type: type,
    defaultNature: nature,
    createdAt: DateTime(2026, 1, 1),
  );
}
