import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'data/backup.dart';
import 'data/journal_store.dart';
import 'data/plugin_notifications.dart';
import 'data/plugin_platform.dart';
import 'domain/book.dart';
import 'domain/notifications.dart';
import 'domain/store.dart';
import 'ui/controller.dart';
import 'ui/theme.dart';

Future<NotificationBackend> _openNotifications() async {
  try {
    return await PluginNotificationBackend.create();
  } catch (_) {
    // The app works without notifications.
    return const NoopNotificationBackend();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dir = await getApplicationDocumentsDirectory();
  final path = '${dir.path}/cafe_book.jsonl';
  final journal = FileJournalStore(path);
  const platform = PluginPlatform();
  final reminder = WeeklyReportReminder(await _openNotifications());
  try {
    final book = await CafeBook.open(journal);
    final controller = AppController(book: book, platform: platform, reminder: reminder);
    await controller.syncReminder();
    runApp(CafeManagerApp(controller: controller));
  } on CorruptJournal {
    runApp(_CorruptApp(path: path, platform: platform, reminder: reminder));
  } catch (_) {
    runApp(const MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: Center(child: Padding(padding: EdgeInsets.all(24), child: Text('تعذر فتح بيانات التطبيق على هذا الهاتف.\nلم يتم حذف أي شيء.', textAlign: TextAlign.center)))),
      ),
    ));
  }
}

/// The data file is damaged in the middle. Nothing is deleted: the file is kept aside and the owner restores a backup.
class _CorruptApp extends StatefulWidget {
  const _CorruptApp({required this.path, required this.platform, required this.reminder});
  final String path;
  final PluginPlatform platform;
  final WeeklyReportReminder reminder;

  @override
  State<_CorruptApp> createState() => _CorruptAppState();
}

class _CorruptAppState extends State<_CorruptApp> {
  AppController? _controller;
  String? _message;

  Future<void> _restore() async {
    try {
      final text = await widget.platform.pickTextFile();
      if (text == null) return;
      parseBackup(text); // check the whole file FIRST; if it is bad nothing is touched
      // Keep the damaged file next to the data (never delete it), then start from an empty book and restore.
      final stamp = DateTime.now().millisecondsSinceEpoch;
      await File(widget.path).rename('${widget.path}.damaged-$stamp');
      final book = await CafeBook.open(FileJournalStore(widget.path));
      await restoreBackup(book, text);
      final controller = AppController(book: book, platform: widget.platform, reminder: widget.reminder);
      await controller.syncReminder();
      setState(() => _controller = controller);
    } on BackupException catch (e) {
      setState(() => _message = e.message);
    } catch (_) {
      setState(() => _message = 'تعذرت الاستعادة. لم يتم حذف أي شيء.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    if (c != null) {
      return CafeManagerApp(controller: c);
    }
    return MaterialApp(
      theme: buildTheme(),
      locale: const Locale('ar', 'EG'),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.warning_amber, size: 48),
                const SizedBox(height: 16),
                const Text('ملف البيانات به تلف', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text('لم يتم حذف أي شيء. اختر ملف نسخة احتياطية لاستعادة بياناتك. الملف التالف سيُحفظ بجانب البيانات.'),
                if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!)),
                const SizedBox(height: 24),
                FilledButton(onPressed: _restore, child: const Text('اختيار نسخة احتياطية')),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
