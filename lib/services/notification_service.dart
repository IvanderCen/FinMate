import '../models/budget_model.dart';
import '../models/notification_model.dart';
import '../repositories/budget_repository.dart';
import '../repositories/notification_repository.dart';
import '../repositories/transaction_repository.dart';
import 'auth_service.dart';
import 'local_notification_service.dart';
import 'notification_settings_service.dart';

/// Membaca notifikasi dan membuat notifikasi otomatis dari aktivitas pengguna.
///
/// Notifikasi dibuat di sisi aplikasi saat peristiwanya terjadi. Setiap
/// notifikasi punya ID tetap, jadi peringatan yang sama tidak terbuat dua kali.
class NotificationService {
  NotificationService({
    NotificationRepository? repo,
    BudgetRepository? budgets,
    TransactionRepository? transactions,
    NotificationSettingsService? settings,
    AuthService? auth,
  }) : _repo = repo ?? NotificationRepository(),
       _budgets = budgets ?? BudgetRepository(),
       _transactions = transactions ?? TransactionRepository(),
       _settings = settings ?? NotificationSettingsService(),
       _auth = auth ?? AuthService();

  final NotificationRepository _repo;
  final BudgetRepository _budgets;
  final TransactionRepository _transactions;
  final NotificationSettingsService _settings;
  final AuthService _auth;

  Stream<List<NotificationModel>> watchNotifications() =>
      _repo.watchNotifications(_auth.uid);

  /// Menyimpan notifikasi ke daftar (ikon lonceng) dan, bila memang baru,
  /// menampilkannya juga di bar atas HP. Jenis yang dimatikan di pengaturan
  /// tidak dibuat sama sekali.
  Future<void> _create(NotificationModel n) async {
    final settings = await _settings.load(n.userId);
    if (n.type == NotificationType.budget && !settings.budgetEnabled) return;
    if (n.type == NotificationType.goal && !settings.goalEnabled) return;

    final created = await _repo.createIfAbsent(n);
    if (!created) return;
    await LocalNotificationService.instance.show(
      id: n.id.hashCode & 0x7fffffff,
      title: n.title,
      body: n.message,
      payload: n.type,
    );
  }

  /// Dipanggil setelah pengeluaran tersimpan. Membuat peringatan bila
  /// pemakaian budget kategori tersebut sudah >= 80% atau melebihi 100%.
  Future<void> checkBudgetAfterExpense({
    required String categoryId,
    required String categoryName,
    required DateTime when,
  }) async {
    final uid = _auth.uid;
    final period = BudgetModel.periodOf(when);

    final budget = await _budgets.findBudget(uid, categoryId, period);
    if (budget == null || budget.amountLimit <= 0) return;

    final spent = await _transactions.sumExpenseInMonth(uid, categoryId, when);
    final ratio = spent / budget.amountLimit;
    final percent = (ratio * 100).round();

    if (ratio >= 1) {
      await _create(
        NotificationModel(
          id: '${categoryId}_${period}_budget_100',
          userId: uid,
          title: 'Anggaran Terlampaui',
          message:
              'Pengeluaran kategori $categoryName sudah melebihi '
              'anggaran bulan ini ($percent%).',
          type: NotificationType.budget,
          date: DateTime.now(),
        ),
      );
    } else if (ratio >= 0.8) {
      await _create(
        NotificationModel(
          id: '${categoryId}_${period}_budget_80',
          userId: uid,
          title: 'Peringatan Anggaran',
          message:
              'Pengeluaran kategori $categoryName sudah mencapai '
              '$percent% dari anggaran.',
          type: NotificationType.budget,
          date: DateTime.now(),
        ),
      );
    }
  }

  /// Dipanggil setelah target tabungan disimpan. [before] dan [after]
  /// adalah progres (0.0 - 1.0) sebelum dan sesudah perubahan.
  Future<void> checkGoalProgress({
    required String goalId,
    required String title,
    required double before,
    required double after,
  }) async {
    final uid = _auth.uid;

    if (after >= 1 && before < 1) {
      await _create(
        NotificationModel(
          id: 'goal_${goalId}_100',
          userId: uid,
          title: 'Target Tercapai',
          message: 'Selamat! Target $title sudah tercapai 100%.',
          type: NotificationType.goal,
          date: DateTime.now(),
        ),
      );
    } else if (after >= 0.5 && before < 0.5) {
      await _create(
        NotificationModel(
          id: 'goal_${goalId}_50',
          userId: uid,
          title: 'Progress Target Tabungan',
          message: 'Target $title kamu sudah mencapai 50%. Terus semangat!',
          type: NotificationType.goal,
          date: DateTime.now(),
        ),
      );
    }
  }
}
