import 'package:flutter/material.dart';

import '../domain/models.dart';
import '../domain/money.dart';
import '../domain/report_text.dart';
import '../domain/reports.dart';
import 'closing_screens.dart';
import 'controller.dart';
import 'daybook_screen.dart';
import 'share.dart';
import 'tokens.dart';
import 'widgets.dart';

/// Weekly report, computed from the real records every time it is opened (never from stored numbers).
/// The week is the 7 days ending at the end of today (offset moves it back by whole weeks).
class WeeklyReportScreen extends StatefulWidget {
  const WeeklyReportScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<WeeklyReportScreen> createState() => _WeeklyReportScreenState();
}

class _WeeklyReportScreenState extends State<WeeklyReportScreen> {
  int _weeksBack = 0;

  AppController get c => widget.controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final now = c.book.now.toLocal();
        final endLocal = DateTime(now.year, now.month, now.day).add(Duration(days: 1 - 7 * _weeksBack));
        final to = endLocal.toUtc();
        final from = endLocal.subtract(const Duration(days: 7)).toUtc();
        final r = PeriodReport.build(c.data, from, to);
        final cash = r.totals.cash;
        final th = Theme.of(context).textTheme;
        final text = weeklyText(r, cafeName: c.cafeName, employeeNames: c.employeeNames, currency: c.currency);
        return Scaffold(
          appBar: AppBar(title: const Text('التقرير الأسبوعي'), actions: [
            IconButton(tooltip: 'معاينة ومشاركة', icon: const Icon(Icons.share), onPressed: () => previewAndShare(context, c, title: 'ملخص الأسبوع', text: text)),
          ]),
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(Tk.s16), children: [
              Row(children: [
                IconButton(onPressed: () => setState(() => _weeksBack++), icon: const Icon(Icons.chevron_right), tooltip: 'الأسبوع السابق'),
                Expanded(
                  child: Text(
                    'من ${dateText(from)} إلى ${dateText(to.subtract(const Duration(days: 1)))}',
                    textAlign: TextAlign.center,
                    style: th.titleMedium,
                  ),
                ),
                IconButton(onPressed: _weeksBack == 0 ? null : () => setState(() => _weeksBack--), icon: const Icon(Icons.chevron_left), tooltip: 'الأسبوع التالي'),
              ]),
              const SizedBox(height: Tk.s12),
              Panel(
                color: Tk.brandSoft,
                child: LabeledMoney(label: 'صافي حركة النقدية المسجلة', value: cash.netCash, currency: c.currency, big: true, hint: 'الداخل ${formatMoney(cash.cashIn)} - الخارج ${formatMoney(cash.cashOut)} (ليس صافي الربح)'),
              ),
              const SizedBox(height: Tk.s12),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  LabeledMoney(label: 'المبيعات المسجلة', value: r.totals.salesTotal, currency: c.currency, hint: 'نقدي ${formatMoney(cash.cashSales)} + آجل ${formatMoney(r.totals.creditSales)}'),
                  const SizedBox(height: Tk.s12),
                  LabeledMoney(label: 'المصروفات', value: cash.expenses, currency: c.currency),
                  const SizedBox(height: Tk.s12),
                  LabeledMoney(label: 'الرواتب المدفوعة', value: cash.salariesPaid, currency: c.currency),
                  const SizedBox(height: Tk.s12),
                  LabeledMoney(label: 'السلف المصروفة', value: cash.advancesGiven, currency: c.currency),
                ]),
              ),
              const SectionTitle('الحسابات حتى الآن'),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  LabeledMoney(label: 'فلوس لنا عند العملاء', value: r.balances.customersTotal, currency: c.currency),
                  const SizedBox(height: Tk.s12),
                  LabeledMoney(label: 'فلوس علينا للموردين', value: r.balances.suppliersTotal, currency: c.currency),
                  const SizedBox(height: Tk.s12),
                  LabeledMoney(label: 'سلف متبقية على العاملين', value: r.balances.advancesTotal, currency: c.currency),
                ]),
              ),
              const SectionTitle('أيام الأسبوع'),
              if (r.days.isEmpty)
                const Panel(child: Text('لا توجد أيام عمل مسجلة في هذا الأسبوع.'))
              else
                Panel(
                  padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: Tk.s4),
                  child: Column(children: [
                    for (final d in r.days)
                      InfoRow(
                        title: dateText(d.openedAt),
                        subtitle: 'مبيعات ${formatMoney(d.totals.salesTotal)}',
                        trailing: Money(d.totals.cash.netCash, currency: c.currency, style: th.titleMedium),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DayBookScreen(controller: c, dayId: d.dayId))),
                      ),
                  ]),
                ),
              if (r.absences.isNotEmpty) ...[
                const SectionTitle('الغياب'),
                Panel(child: Column(children: [for (final e in r.absences.entries) InfoRow(title: c.employeeNames[e.key] ?? '', trailing: Num('${e.value}', style: th.titleMedium))])),
              ],
              const SectionTitle('النواقص'),
              Panel(child: Text('أصناف لم تُشترَ بعد: ${r.openShortages}', style: th.bodyLarge)),
            ]),
          ),
        );
      },
    );
  }
}

/// All saved closings (days and shifts), newest first.
class ClosingsHistoryScreen extends StatelessWidget {
  const ClosingsHistoryScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final list = c.data.closings.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return Scaffold(
          appBar: AppBar(title: const Text('الإقفالات السابقة')),
          body: SafeArea(
            child: list.isEmpty
                ? const EmptyState(icon: Icons.lock_outline, title: 'لا توجد إقفالات بعد', body: 'أول ما تقفل شيفت أو يوم يظهر ملخصه هنا.')
                : ListView(padding: const EdgeInsets.all(Tk.s16), children: [
                    Panel(
                      padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: Tk.s4),
                      child: Column(children: [
                        for (final rec in list) _row(context, c, rec),
                      ]),
                    ),
                  ]),
          ),
        );
      },
    );
  }

  Widget _row(BuildContext context, AppController c, ClosingRecord rec) {
    final s = ClosingSummary.fromJson(rec.summary);
    final isDay = rec.kind == ClosingKind.day;
    final shiftName = isDay ? null : (c.data.shifts[rec.refId]?.name ?? s.title);
    final d = s.difference;
    return InfoRow(
      leading: Icon(isDay ? Icons.today : Icons.schedule, color: rec.superseded ? Tk.inkSoft : Tk.brand),
      title: isDay ? 'يوم ${dateText(s.openedAt)}' : 'شيفت $shiftName - ${dateText(s.openedAt)}',
      subtitle: rec.superseded ? 'أُعيد فتحه: ${rec.reopenReason ?? ''}' : 'صافي الحركة ${formatMoney(s.totals.cash.netCash)} ${c.currency}',
      trailing: rec.superseded
          ? const StatusPill('قديم', icon: Icons.history, tone: Tone.warn)
          : StatusPill(d == 0 ? 'بدون فرق' : (d > 0 ? 'زيادة ${formatMoney(d)}' : 'عجز ${formatMoney(-d)}'), tone: d == 0 ? Tone.good : (d > 0 ? Tone.warn : Tone.bad)),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ClosingDetailScreen(controller: c, closingId: rec.id))),
    );
  }
}

/// Pick any day to open its day book.
class DaysListScreen extends StatelessWidget {
  const DaysListScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final days = c.data.days.values.toList()..sort((a, b) => b.openedAt.compareTo(a.openedAt));
        return Scaffold(
          appBar: AppBar(title: const Text('دفتر اليومية')),
          body: SafeArea(
            child: days.isEmpty
                ? const EmptyState(icon: Icons.menu_book_outlined, title: 'لا توجد أيام بعد', body: 'افتح يومًا وسجّل عمليات لتظهر هنا.')
                : ListView(padding: const EdgeInsets.all(Tk.s16), children: [
                    Panel(
                      padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: Tk.s4),
                      child: Column(children: [
                        for (final d in days)
                          InfoRow(
                            title: dateText(d.openedAt),
                            subtitle: '${d.isOpen ? 'مفتوح' : 'مقفول'} - ${c.data.txsOfDay(d.id).length} عملية',
                            trailing: Money(Totals.of(c.data.txsOfDay(d.id)).cash.netCash, currency: c.currency, style: Theme.of(context).textTheme.titleMedium),
                            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DayBookScreen(controller: c, dayId: d.id))),
                          ),
                      ]),
                    ),
                  ]),
          ),
        );
      },
    );
  }
}
