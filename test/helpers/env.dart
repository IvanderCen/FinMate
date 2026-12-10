import 'package:finmate/models/app_user.dart';
import 'package:finmate/models/category_model.dart';
import 'package:finmate/models/notification_model.dart';
import 'package:finmate/models/saving_goal.dart';
import 'package:finmate/models/saving_log.dart';
import 'package:finmate/models/transaction_model.dart';
import 'package:finmate/services/auth_service.dart';
import 'package:finmate/services/balance_service.dart';
import 'package:finmate/services/budget_service.dart';
import 'package:finmate/services/category_service.dart';
import 'package:finmate/services/saving_goal_service.dart';
import 'package:finmate/services/transaction_service.dart';
import 'package:finmate/services/user_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// Matcher: melempar AppException dengan pesan persis [message].
Matcher throwsAppException(String message) => throwsA(
      isA<AppException>().having((e) => e.message, 'message', message),
    );

/// Satu paket fake + service sungguhan yang saling terhubung, supaya setiap
/// test cukup mengatur data awalnya.
class TestEnv {
  TestEnv({
    int initialBalance = 0,
    List<TransactionModel>? transactions,
    List<SavingGoal>? goals,
    List<SavingLog>? logs,
    List<CategoryModel>? categories,
    List<NotificationModel>? notificationItems,
    String? uid = 'u1',
  })  : authRepo = FakeAuthRepository(uid: uid),
        userRepo = FakeUserRepository(
          user: AppUser(
            id: 'u1',
            name: 'Tester',
            email: 't@mail.com',
            initialBalance: initialBalance,
            createdAt: DateTime(2026),
          ),
        ),
        txRepo = FakeTransactionRepository(transactions),
        goalRepo = FakeSavingGoalRepository(goals, logs),
        categoryRepo = FakeCategoryRepository(categories: categories),
        budgetRepo = FakeBudgetRepository(),
        notifications = FakeNotificationService(notificationItems),
        reminder = FakeReminderService() {
    auth = AuthService(auth: authRepo, users: userRepo);
    balance = BalanceService(
      transactions: txRepo,
      users: userRepo,
      goals: goalRepo,
      auth: auth,
    );
    savings = SavingGoalService(
      repo: goalRepo,
      auth: auth,
      notifications: notifications,
      balance: balance,
    );
    transactionsService = TransactionService(
      repo: txRepo,
      auth: auth,
      notifications: notifications,
      balance: balance,
      reminder: reminder,
    );
    users = UserService(repo: userRepo, auth: auth, balance: balance);
    categoriesService = CategoryService(repo: categoryRepo, auth: auth);
    budgets = BudgetService(repo: budgetRepo, auth: auth);
  }

  final FakeAuthRepository authRepo;
  final FakeUserRepository userRepo;
  final FakeTransactionRepository txRepo;
  final FakeSavingGoalRepository goalRepo;
  final FakeNotificationService notifications;
  final FakeReminderService reminder;
  final FakeCategoryRepository categoryRepo;
  final FakeBudgetRepository budgetRepo;

  late final AuthService auth;
  late final BalanceService balance;
  late final SavingGoalService savings;
  late final TransactionService transactionsService;
  late final UserService users;
  late final CategoryService categoriesService;
  late final BudgetService budgets;
}
