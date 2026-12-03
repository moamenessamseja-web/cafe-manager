import 'package:flutter/material.dart';

import '../data/backup.dart';
import '../domain/money.dart';
import 'controller.dart';
import 'tokens.dart';
import 'widgets.dart';

const Map<String, String> _colLabels = {
  'employee': 'موظفون',
  'party': 'عملاء وموردون',
  'shortage': 'نواقص',
  'tx': 'عمليات مالية',
  'attendance': 'سجلات حضور',
  'day': 'أيام',
  'shift': 'شيفتات',
  'closing': 'إقفالات',
};

class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key, required this.controller});
  final AppController controller;

  Future<void> _export(BuildContext context) async {
    final c = controller;
    await c.run(context, () async {
      final now = c.book.now;
      final text = exportBackup(c.data, createdAt: now);
      final name = backupFileName(now);
      await c.platform.saveCopy(name, text);
      await c.platform.shareFile(filename: name, content: text, mimeType: 'application/json');
    }, success: 'تم إنشاء النسخة الاحتياطية');
  }

  Future<void> _restore(BuildContext context) async {
    final c = controller;
    final messenger = ScaffoldMessenger.of(context);
    String? text;
    try {
      text = await c.platform.pickTextFile();
    } catch (_) {
      toast(messenger, 'تعذر قراءة الملف', error: true);
      return;
    }
    if (text == null || !context.mounted) return;
    ParsedBackup parsed;
    try {
      parsed = parseBackup(text);
    } on BackupException catch (e) {
      toast(messenger, e.message, error: true);
      return;
    }
    final info = parsed.info;
    final current = c.data;
    final different = current.profile != null && current.hasBusinessRecords && current.profile!.businessId != info.businessId;
    final lines = [
      for (final e in _colLabels.entries)
        if ((info.counts[e.key] ?? 0) > 0) '${e.value}: ${info.counts[e.key]}',
    ].join('\n');
    final ok = await askConfirm(
      context,
      title: 'استعادة هذه النسخة؟',
      body: 'نشاط: ${info.businessName}\nتاريخ النسخة: ${dateTimeText(info.createdAt)}\n$lines\n\n'
          'ستحل هذه البيانات محل كل البيانات الحالية (لن يتم دمجها). قبل الاستبدال يُحفظ تلقائيًا نسخة من بياناتك الحالية.'
          '${different ? '\n\nتنبيه: هذه النسخة تخص نشاطًا مختلفًا عن النشاط الحالي.' : ''}',
      confirm: 'استعادة',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    await c.run(context, () async {
      await restoreBackup(c.book, text!, allowDifferentBusiness: true, saveAutoBackup: (n, content) async {
        await c.platform.saveCopy(n, content);
      });
      await c.syncReminder();
    }, success: 'تمت استعادة البيانات بنجاح');
  }

  @override
  Widget build(BuildContext context) {
    final th = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('النسخ الاحتياطي والاستعادة')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final counts = controller.data.counts();
            final n = counts['tx'] ?? 0;
            return ListView(
              padding: const EdgeInsets.all(Tk.s16),
              children: [
                Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('بيانات النشاط على هذا الهاتف', style: th.titleMedium),
                    const SizedBox(height: Tk.s8),
                    Text('عمليات مالية: $n - موظفون: ${counts['employee'] ?? 0} - عملاء وموردون: ${counts['party'] ?? 0} - إقفالات: ${counts['closing'] ?? 0}', style: th.bodyMedium),
                    const SizedBox(height: Tk.s4),
                    Text('البيانات محفوظة على هذا الهاتف فقط. لو ضاع الهاتف تضيع البيانات إلا لو لديك نسخة احتياطية.', style: th.bodySmall),
                  ]),
                ),
                const SizedBox(height: Tk.s16),
                FilledButton.icon(
                  onPressed: () => _export(context),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('إنشاء نسخة احتياطية ومشاركتها'),
                ),
                const SizedBox(height: Tk.s4),
                Text('تُحفظ نسخة داخل التطبيق وتفتح قائمة المشاركة لتحفظ الملف في الملفات أو جوجل درايف أو ترسله لنفسك على واتساب.', style: th.bodySmall),
                const SizedBox(height: Tk.s24),
                OutlinedButton.icon(
                  onPressed: () => _restore(context),
                  icon: const Icon(Icons.download),
                  label: const Text('استعادة من ملف'),
                ),
                const SizedBox(height: Tk.s4),
                Text('يتم فحص الملف بالكامل أولًا. الملف التالف أو غير المتوافق يُرفض ولا تتغير بياناتك.', style: th.bodySmall),
                const SizedBox(height: Tk.s24),
                Panel(
                  color: Tk.warnSoft,
                  child: Row(children: [
                    const Icon(Icons.shield_outlined, color: Tk.warn),
                    const SizedBox(width: Tk.s12),
                    Expanded(child: Text('ملف النسخة يحتوي كل أرقام كافيهك. لا ترسله إلا لشخص تثق به.', style: th.bodySmall)),
                  ]),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
