import 'package:flutter/material.dart';

import '../data/backup.dart';
import '../data/platform.dart';
import '../domain/book.dart';
import '../domain/models.dart';
import '../domain/notifications.dart';
import '../domain/store.dart';
import 'widgets.dart';

/// Connects the screens to the book. Every action goes through [run]: the success message appears only after the
/// record is really saved, and a failure never changes any data.
class AppController extends ChangeNotifier {
  AppController({required this.book, required this.platform, required this.reminder}) {
    book.addListener(notifyListeners);
  }

  final CafeBook book;
  final PlatformServices platform;
  final WeeklyReportReminder reminder;

  @override
  void dispose() {
    book.removeListener(notifyListeners);
    super.dispose();
  }

  CafeData get data => book.data;
  Profile? get profile => book.data.profile;
  String get cafeName => profile?.name ?? 'مدير الكافيه';
  String get currency => profile?.currencyLabel ?? 'جنيه';

  Map<String, String> get employeeNames => {for (final e in data.employees.values) e.id: e.name};
  Map<String, String> get partyNames => {for (final p in data.parties.values) p.id: p.name};

  /// Runs [action]; shows [success] after it finished, or a clear message when it failed. Returns true on success.
  Future<bool> run(BuildContext context, Future<void> Function() action, {String? success}) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      if (success != null) toast(messenger, success);
      return true;
    } on RuleViolation catch (e) {
      toast(messenger, e.message, error: true);
    } on BackupException catch (e) {
      toast(messenger, e.message, error: true);
    } on FormatException catch (e) {
      toast(messenger, e.message, error: true);
    } catch (_) {
      toast(messenger, 'تعذر الحفظ ولم يتم تغيير أي بيانات. حاول مرة أخرى.', error: true);
    }
    return false;
  }

  Future<void> syncReminder() => reminder.sync(profile?.weeklyReport ?? false);
}
