import 'package:finmate/models/app_user.dart';
import 'package:finmate/models/budget_model.dart';
import 'package:finmate/models/category_model.dart';
import 'package:finmate/models/notification_model.dart';
import 'package:finmate/models/saving_goal.dart';
import 'package:finmate/models/saving_log.dart';
import 'package:finmate/models/transaction_model.dart';
import 'package:finmate/repositories/auth_repository.dart';
import 'package:finmate/repositories/budget_repository.dart';
import 'package:finmate/repositories/category_repository.dart';
import 'package:finmate/repositories/saving_goal_repository.dart';
import 'package:finmate/repositories/transaction_repository.dart';
import 'package:finmate/repositories/user_repository.dart';
import 'package:finmate/services/notification_service.dart';
import 'package:finmate/services/reminder_service.dart';
import 'package:finmate/services/auth_service.dart' show AppException;
import 'package:finmate/services/support_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeUser extends Fake implements User {
  FakeUser(this._uid, {String? email}) : _email = email ?? '$_uid@mail.com';
  final String _uid;
  final String _email;

  @override
  String get uid => _uid;

  @override
  String? get email => _email;
}

class FakeCredential extends Fake implements UserCredential {
  FakeCredential(this._user);
  final User _user;

  @override
  User? get user => _user;
}

/// AuthRepository palsu. Set [signInError] / [registerError] untuk
/// mensimulasikan kegagalan Firebase Auth.
class FakeAuthRepository extends Fake implements AuthRepository {
  FakeAuthRepository({String? uid = 'u1'})
    : _user = uid == null ? null : FakeUser(uid);

  User? _user;
  FirebaseAuthException? signInError;
  FirebaseAuthException? registerError;
  FirebaseAuthException? resetError;
  FirebaseAuthException? reauthError;
  FirebaseAuthException? updatePasswordError;

  String? reauthEmail;
  String? reauthPassword;
  String? newPassword;

  String? lastSignInEmail;
  String? lastSignInPassword;
  String? lastRegisterEmail;
  String? lastResetEmail;
  bool signedOut = false;

  @override
  User? get currentUser => _user;

  @override
  Stream<User?> authStateChanges() => Stream.value(_user);

  @override
  Future<UserCredential> signIn(String email, String password) async {
    lastSignInEmail = email;
    lastSignInPassword = password;
    if (signInError != null) throw signInError!;
    return FakeCredential(_user ?? FakeUser('u1'));
  }

  @override
  Future<UserCredential> register(String email, String password) async {
    lastRegisterEmail = email;
    if (registerError != null) throw registerError!;
    return FakeCredential(FakeUser('new-uid'));
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    lastResetEmail = email;
    if (resetError != null) throw resetError!;
  }

  @override
  Future<void> reauthenticate(String email, String password) async {
    reauthEmail = email;
    reauthPassword = password;
    if (reauthError != null) throw reauthError!;
  }

  @override
  Future<void> updatePassword(String password) async {
    if (updatePasswordError != null) throw updatePasswordError!;
    newPassword = password;
  }

  @override
  Future<void> signOut() async {
    signedOut = true;
    _user = null;
  }
}

class FakeUserRepository extends Fake implements UserRepository {
  FakeUserRepository({this.user});

  AppUser? user;
  AppUser? created;
  final List<Map<String, dynamic>> merges = [];

  @override
  Future<void> createUser(AppUser u) async => created = u;

  @override
  Future<AppUser?> getUser(String uid) async => user;

  @override
  Stream<AppUser?> watchUser(String uid) => Stream.value(user);

  @override
  Future<void> merge(String uid, Map<String, dynamic> data) async {
    merges.add(data);
  }
}

class FakeTransactionRepository extends Fake implements TransactionRepository {
  FakeTransactionRepository([List<TransactionModel>? items])
    : items = items ?? [];

  final List<TransactionModel> items;
  final List<TransactionModel> added = [];
  final Map<String, Map<String, dynamic>> updates = {};
  final List<String> deleted = [];

  @override
  Future<List<TransactionModel>> getActive(String uid) async => items;

  @override
  Stream<List<TransactionModel>> watchTransactions(String uid) =>
      Stream.value(items);

  @override
  Future<void> add(TransactionModel t) async => added.add(t);

  @override
  Future<void> update(String id, Map<String, dynamic> data) async {
    updates[id] = data;
  }

  @override
  Future<void> softDelete(String id) async => deleted.add(id);
}

class FakeSavingGoalRepository extends Fake implements SavingGoalRepository {
  FakeSavingGoalRepository([List<SavingGoal>? goals, List<SavingLog>? logs])
    : goals = goals ?? [],
      logs = logs ?? [];

  final List<SavingGoal> goals;
  final List<SavingLog> logs;

  SavingGoal? setGoal;
  SavingLog? setLog;

  String? updatedId;
  Map<String, dynamic>? updatedData;
  SavingLog? updatedLog;

  String? deletedId;
  SavingLog? deletedLog;
  int writeCount = 0;

  @override
  String newId() => 'new-goal-id';

  @override
  Future<List<SavingGoal>> getActive(String uid) async => goals;

  @override
  Stream<List<SavingGoal>> watchGoals(String uid) => Stream.value(goals);

  @override
  Stream<List<SavingLog>> watchLogs(String uid) => Stream.value(logs);

  @override
  Future<void> setWithLog(SavingGoal goal, SavingLog? log) async {
    writeCount++;
    setGoal = goal;
    setLog = log;
  }

  @override
  Future<void> updateWithLog(
    String id,
    Map<String, dynamic> data,
    SavingLog? log,
  ) async {
    writeCount++;
    updatedId = id;
    updatedData = data;
    updatedLog = log;
  }

  @override
  Future<void> softDeleteWithLog(String id, SavingLog? log) async {
    writeCount++;
    deletedId = id;
    deletedLog = log;
  }
}

class FakeBudgetRepository extends Fake implements BudgetRepository {
  List<BudgetModel>? upserts;
  List<String>? deleteIds;
  int applyCount = 0;

  @override
  Stream<List<BudgetModel>> watchBudgets(String uid, String periodMonth) =>
      Stream.value(const []);

  @override
  Future<void> applyChanges({
    required List<BudgetModel> upserts,
    required List<String> deleteIds,
  }) async {
    applyCount++;
    this.upserts = upserts;
    this.deleteIds = deleteIds;
  }
}

class FakeCategoryRepository extends Fake implements CategoryRepository {
  FakeCategoryRepository({
    this.hasData = false,
    List<CategoryModel>? categories,
  }) : categories = categories ?? [];

  bool hasData;
  final List<CategoryModel> categories;
  List<CategoryModel>? created;
  int createCount = 0;

  @override
  Stream<List<CategoryModel>> watchCategories(String uid) =>
      Stream.value(categories);

  @override
  Future<bool> hasAny(String uid) async => hasData;

  @override
  Future<void> createMany(List<CategoryModel> list) async {
    createCount++;
    created = list;
  }
}

/// NotificationService palsu: hanya mencatat pemanggilan.
class FakeNotificationService extends Fake implements NotificationService {
  FakeNotificationService([List<NotificationModel>? items])
    : items = items ?? [];

  final List<NotificationModel> items;
  final List<Map<String, Object?>> goalCalls = [];
  final List<Map<String, Object?>> budgetCalls = [];

  @override
  Stream<List<NotificationModel>> watchNotifications() => Stream.value(items);

  @override
  Future<void> checkGoalProgress({
    required String goalId,
    required String title,
    required double before,
    required double after,
  }) async {
    goalCalls.add({
      'goalId': goalId,
      'title': title,
      'before': before,
      'after': after,
    });
  }

  @override
  Future<void> checkBudgetAfterExpense({
    required String categoryId,
    required String categoryName,
    required DateTime when,
  }) async {
    budgetCalls.add({
      'categoryId': categoryId,
      'categoryName': categoryName,
      'when': when,
    });
  }
}

/// ReminderService palsu: hanya menghitung berapa kali `sync` dipanggil.
class FakeReminderService extends Fake implements ReminderService {
  int syncCount = 0;

  @override
  Future<void> sync() async => syncCount++;
}

/// SupportService palsu: mencatat pengaduan yang dikirim.
class FakeSupportService extends Fake implements SupportService {
  AppException? error;
  Map<String, String>? sent;

  @override
  Future<void> kirimPengaduan({
    required String nama,
    required String email,
    required String kategori,
    required String deskripsi,
  }) async {
    if (error != null) throw error!;
    sent = {
      'nama': nama,
      'email': email,
      'kategori': kategori,
      'deskripsi': deskripsi,
    };
  }
}
