import 'package:flutter/material.dart';

import 'backup_screen.dart';
import 'controller.dart';
import 'reports_screens.dart';
import 'settings_screens.dart';
import 'tokens.dart';
import 'widgets.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key, required this.controller});
  final AppController controller;

  void _go(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final p = c.profile!;
        Widget tile(IconData i, String t, String s, Widget page) => InfoRow(
              leading: Icon(i, color: Tk.brand),
              title: t,
              subtitle: s,
              trailing: const Icon(Icons.chevron_left, color: Tk.inkSoft),
              onTap: () => _go(context, page),
            );
        return ListView(padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s8, Tk.s16, 96), children: [
          const SectionTitle('التقارير'),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: Tk.s4),
            child: Column(children: [
              tile(Icons.date_range, 'التقرير الأسبوعي', 'ملخص آخر 7 أيام مع معاينة ومشاركة', WeeklyReportScreen(controller: c)),
              tile(Icons.menu_book_outlined, 'دفتر اليومية', 'كل عمليات أي يوم', DaysListScreen(controller: c)),
              tile(Icons.lock_outline, 'الإقفالات السابقة', 'ملخصات الأيام والشيفتات وإعادة الفتح', ClosingsHistoryScreen(controller: c)),
            ]),
          ),
          const SectionTitle('حماية البيانات'),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: Tk.s4),
            child: tile(Icons.backup_outlined, 'النسخ الاحتياطي والاستعادة', 'احفظ بياناتك واسترجعها على أي هاتف', BackupScreen(controller: c)),
          ),
          const SectionTitle('الإعدادات'),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: Tk.s4),
            child: Column(children: [
              tile(Icons.storefront_outlined, 'هوية الكافيه', 'الاسم والشعار واللون', IdentityScreen(controller: c)),
              tile(Icons.schedule, 'الشيفتات', p.shiftDefs.isEmpty ? 'لم يتم تعريف شيفتات' : '${p.shiftDefs.length} شيفت معرّف', ShiftDefsScreen(controller: c)),
              // Its own Material: inside the Panel's coloured box the switch paints its
              // ink on the panel background, where it stays invisible (Flutter reports it).
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تذكير تقرير الجمعة'),
                  subtitle: const Text('إشعار كل جمعة 10 صباحًا: ملخص أسبوعك جاهز'),
                  value: p.weeklyReport,
                  onChanged: (v) async {
                    final messenger = ScaffoldMessenger.of(context);
                    if (v) {
                      final granted = await c.reminder.backend.requestPermission();
                      if (!granted) {
                        toast(messenger, 'لم يتم السماح بالإشعارات من إعدادات الهاتف', error: true);
                        return;
                      }
                    }
                    if (!context.mounted) return;
                    final ok = await c.run(context, () async {
                      await c.book.updateProfile(weeklyReport: v);
                    });
                    if (ok) await c.syncReminder();
                  },
                ),
              ),
            ]),
          ),
          const SizedBox(height: Tk.s24),
          Text('مدير الكافيه - البيانات محفوظة على هذا الهاتف فقط بدون إنترنت.', style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
        ]);
      },
    );
  }
}
