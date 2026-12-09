/// Local notifications behind a small interface (so the rules can be tested with a fake).
library;

abstract class NotificationBackend {
  Future<bool> permissionGranted();
  Future<bool> requestPermission();

  /// Repeats every week on [weekday] (DateTime.monday..sunday) at [hour]:[minute] Cairo time.
  Future<void> scheduleWeekly({
    required int id,
    required String title,
    required String body,
    required int weekday,
    required int hour,
    required int minute,
  });
  Future<void> cancel(int id);
}

class NoopNotificationBackend implements NotificationBackend {
  const NoopNotificationBackend();
  @override
  Future<bool> permissionGranted() async => false;
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> scheduleWeekly({
    required int id,
    required String title,
    required String body,
    required int weekday,
    required int hour,
    required int minute,
  }) async {}
  @override
  Future<void> cancel(int id) async {}
}

const int kWeeklyReportNotificationId = 4001;
const String kWeeklyReportTitle = 'مدير الكافيه';

/// The text is fixed on purpose: a notification never carries numbers, the report is computed when the app opens.
const String kWeeklyReportBody = 'ملخص أسبوعك جاهز';

class WeeklyReportReminder {
  WeeklyReportReminder(this.backend);
  final NotificationBackend backend;

  /// Friday at 10:00. Never throws: a notification problem must not break a saved action.
  Future<void> sync(bool enabled) async {
    try {
      if (!enabled) {
        await backend.cancel(kWeeklyReportNotificationId);
        return;
      }
      if (!await backend.permissionGranted()) return;
      await backend.scheduleWeekly(
        id: kWeeklyReportNotificationId,
        title: kWeeklyReportTitle,
        body: kWeeklyReportBody,
        weekday: DateTime.friday,
        hour: 10,
        minute: 0,
      );
    } catch (_) {}
  }
}
