/// Pengaturan notifikasi satu pengguna (disimpan di HP, bukan di Firestore).
class NotificationSettings {
  final bool budgetEnabled;
  final bool goalEnabled;
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;

  const NotificationSettings({
    this.budgetEnabled = true,
    this.goalEnabled = true,
    this.reminderEnabled = true,
    this.reminderHour = 20,
    this.reminderMinute = 0,
  });

  NotificationSettings copyWith({
    bool? budgetEnabled,
    bool? goalEnabled,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
  }) {
    return NotificationSettings(
      budgetEnabled: budgetEnabled ?? this.budgetEnabled,
      goalEnabled: goalEnabled ?? this.goalEnabled,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
    );
  }
}
