import 'package:flutter/material.dart';

import '../domain/models.dart';
import '../domain/money.dart';
import '../domain/report_text.dart';
import '../domain/reports.dart';
import 'controller.dart';
import 'share.dart';
import 'tokens.dart';
import 'widgets.dart';

/// The numbers of a shift or day closing, laid out as a review. Used before confirming and for saved closings.
class SummaryView extends StatelessWidget {
  const SummaryView({super.key, required this.s, required this.currency});
  final ClosingSummary s;
  final String currency;

  Widget _line(BuildContext ctx, String label, int v, {Tone tone = Tone.neutral}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(label, style: Theme.of(ctx).textTheme.bodyMedium)),
          Money(v, currency: currency, style: Theme.of(ctx).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700, color: toneColor(tone))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final c = s.totals.cash;
    final diff = s.difference;
    final th = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('النقدية الداخلة', style: th.titleMedium),
            const SizedBox(height: Tk.s8),
            _line(context, 'مبيعات نقدية', c.cashSales),
            _line(context, 'تحصيلات من العملاء', c.customerCollections),
            _line(context, 'إيرادات نقدية أخرى', c.otherCashIn),
            _line(context, 'سلف تم ردها', c.advancesRepaid),
            const Divider(),
            _line(context, 'إجمالي الداخل', c.cashIn, tone: Tone.good),
          ]),
        ),
        const SizedBox(height: Tk.s12),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('النقدية الخارجة', style: th.titleMedium),
            const SizedBox(height: Tk.s8),
            _line(context, 'سداد للموردين', c.supplierPayments),
            _line(context, 'سلف للعاملين', c.advancesGiven),
            _line(context, 'رواتب مدفوعة', c.salariesPaid),
            _line(context, 'مصروفات', c.expenses),
            _line(context, 'مدفوعات أخرى', c.otherCashOut),
            const Divider(),
            _line(context, 'إجمالي الخارج', c.cashOut, tone: Tone.bad),
          ]),
        ),
        const SizedBox(height: Tk.s12),
        Panel(
          color: Tk.brandSoft,
          child: LabeledMoney(
            label: 'صافي حركة النقدية المسجلة',
            value: c.netCash,
            currency: currency,
            big: true,
            hint: 'الداخل ناقص الخارج حسب ما تم تسجيله. هذا ليس صافي الربح.',
          ),
        ),
        const SizedBox(height: Tk.s12),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('حركة الحسابات', style: th.titleMedium),
            const SizedBox(height: Tk.s8),
            _line(context, 'مبيعات آجلة (بدون نقدية)', s.totals.creditSales),
            _line(context, 'بضاعة مستلمة بالأجل (بدون نقدية)', s.totals.supplierDeliveries),
            _line(context, 'إجمالي المبيعات المسجلة', s.totals.salesTotal),
            const Divider(),
            _line(context, 'فلوس لنا عند العملاء (الرصيد الحالي)', s.customersBalance),
            _line(context, 'فلوس علينا للموردين (الرصيد الحالي)', s.suppliersBalance),
            _line(context, 'سلف متبقية على العاملين', s.advancesBalance),
          ]),
        ),
        const SizedBox(height: Tk.s12),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('العهدة (الدرج)', style: th.titleMedium),
            const SizedBox(height: Tk.s8),
            _line(context, 'رصيد بداية الدرج', s.openingCash),
            _line(context, 'الرصيد المتوقع', s.expectedCash),
            _line(context, 'الرصيد الفعلي بعد العد', s.countedCash),
            const SizedBox(height: Tk.s8),
            StatusPill(
              diff == 0
                  ? 'لا يوجد فرق'
                  : diff > 0
                      ? 'زيادة ${formatMoney(diff)} $currency'
                      : 'عجز ${formatMoney(-diff)} $currency',
              icon: diff == 0 ? Icons.check_circle : (diff > 0 ? Icons.arrow_upward : Icons.arrow_downward),
              tone: diff == 0 ? Tone.good : (diff > 0 ? Tone.warn : Tone.bad),
            ),
          ]),
        ),
        if (s.shiftLines.isNotEmpty) ...[
          const SizedBox(height: Tk.s12),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('الشيفتات', style: th.titleMedium),
              const SizedBox(height: Tk.s8),
              for (final l in s.shiftLines)
                InfoRow(
                  title: l.name,
                  subtitle: 'متوقع ${formatMoney(l.expectedCash)}${l.countedCash == null ? '' : ' - فعلي ${formatMoney(l.countedCash!)}'}',
                  trailing: l.difference == null
                      ? null
                      : StatusPill(
                          l.difference == 0 ? 'بدون فرق' : (l.difference! > 0 ? 'زيادة ${formatMoney(l.difference!)}' : 'عجز ${formatMoney(-l.difference!)}'),
                          tone: l.difference == 0 ? Tone.good : (l.difference! > 0 ? Tone.warn : Tone.bad),
                        ),
                ),
              if (s.unassignedNetCash != 0) Text('حركة نقدية غير مرتبطة بشيفت: ${formatMoney(s.unassignedNetCash)} $currency', style: th.bodySmall),
              if (s.handoffGaps.any((g) => g != 0))
                Text('تنبيه: رصيد بداية بعض الشيفتات لا يطابق ما انتهى به الشيفت السابق.', style: th.bodySmall?.copyWith(color: Tk.warn)),
            ]),
          ),
        ],
      ],
    );
  }
}

/// Count the drawer, see the difference live, review, then confirm.
class CloseScreen extends StatefulWidget {
  const CloseScreen({super.key, required this.controller, required this.kind, required this.refId});
  final AppController controller;
  final ClosingKind kind;
  final String refId;

  @override
  State<CloseScreen> createState() => _CloseScreenState();
}

class _CloseScreenState extends State<CloseScreen> {
  final _counted = TextEditingController();
  bool _touched = false;
  bool _busy = false;

  AppController get c => widget.controller;
  bool get isDay => widget.kind == ClosingKind.day;

  @override
  void dispose() {
    _counted.dispose();
    super.dispose();
  }

  ClosingSummary? _preview(int counted) {
    final now = c.book.now;
    if (isDay) {
      final d = c.data.days[widget.refId];
      return d == null ? null : Reports.daySummary(c.data, d, counted, now);
    }
    final s = c.data.shifts[widget.refId];
    return s == null ? null : Reports.shiftSummary(c.data, s, counted, now);
  }

  Future<void> _confirm(int counted) async {
    final ok = await askConfirm(
      context,
      title: isDay ? 'قفل اليوم؟' : 'قفل الشيفت؟',
      body: 'سيتم حفظ ملخص الإقفال. يمكنك لاحقًا مراجعته أو إعادة الفتح مع كتابة السبب.',
      confirm: 'اعتماد وقفل',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    ClosingSummary? result;
    final saved = await c.run(context, () async {
      result = isDay ? await c.book.closeDay(widget.refId, countedCash: counted) : await c.book.closeShift(widget.refId, countedCash: counted);
    }, success: isDay ? 'تم قفل اليوم وحفظ الملخص' : 'تم قفل الشيفت وحفظ الملخص');
    if (!mounted) return;
    if (!saved) {
      setState(() => _busy = false);
      return;
    }
    final r = result!;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => ClosedSummaryScreen(controller: c, summary: r, title: isDay ? 'ملخص اليوم' : 'ملخص الشيفت'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final base = _preview(0);
        if (base == null) return const Scaffold(body: Center(child: Text('غير موجود')));
        final expected = base.expectedCash;
        final typed = parseMoney(_counted.text);
        final counted = _touched ? typed : expected;
        final summary = counted == null ? null : _preview(counted);
        final openShifts = isDay ? c.data.shiftsOfDay(widget.refId).where((s) => s.isOpen).toList() : <ShiftSession>[];
        return Scaffold(
          appBar: AppBar(title: Text(isDay ? 'قفل اليوم' : 'قفل الشيفت')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(Tk.s16),
              children: [
                if (openShifts.isNotEmpty)
                  Panel(
                    color: Tk.warnSoft,
                    child: Row(children: [
                      const Icon(Icons.warning_amber, color: Tk.warn),
                      const SizedBox(width: Tk.s12),
                      Expanded(child: Text('يوجد شيفت مفتوح (${openShifts.map((s) => s.name).join('، ')}). اقفله أولًا ثم ارجع لقفل اليوم.')),
                    ]),
                  ),
                if (openShifts.isNotEmpty) const SizedBox(height: Tk.s12),
                Panel(
                  color: Tk.brandSoft,
                  child: LabeledMoney(
                    label: 'الرصيد المتوقع في الدرج',
                    value: expected,
                    currency: c.currency,
                    big: true,
                    hint: 'رصيد البداية + الداخل - الخارج',
                  ),
                ),
                const SizedBox(height: Tk.s12),
                AmountField(
                  controller: _counted,
                  label: 'النقدية الفعلية بعد العد',
                  helper: _touched ? (typed == null ? 'اكتب مبلغًا صحيحًا' : null) : 'اكتب ما عددته في الدرج (المعروض الآن = المتوقع)',
                  onChanged: (_) => setState(() => _touched = true),
                ),
                const SizedBox(height: Tk.s16),
                if (summary != null) SummaryView(s: summary, currency: c.currency),
                const SizedBox(height: Tk.s24),
                SizedBox(
                  height: 56,
                  child: FilledButton.icon(
                    onPressed: (_busy || summary == null || openShifts.isNotEmpty) ? null : () => _confirm(counted!),
                    icon: const Icon(Icons.lock),
                    label: Text(isDay ? 'اعتماد وقفل اليوم' : 'اعتماد وقفل الشيفت'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The saved result right after closing.
class ClosedSummaryScreen extends StatelessWidget {
  const ClosedSummaryScreen({super.key, required this.controller, required this.summary, required this.title});
  final AppController controller;
  final ClosingSummary summary;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: [
        IconButton(
          tooltip: 'معاينة ومشاركة',
          icon: const Icon(Icons.share),
          onPressed: () => previewAndShare(context, c, title: title, text: closingText(summary, cafeName: c.cafeName, currency: c.currency)),
        ),
      ]),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Tk.s16),
          children: [
            SummaryView(s: summary, currency: c.currency),
            const SizedBox(height: Tk.s16),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.done),
              label: const Text('تم'),
            ),
          ],
        ),
      ),
    );
  }
}

/// A saved closing from the history, with re-open (needs a reason).
class ClosingDetailScreen extends StatelessWidget {
  const ClosingDetailScreen({super.key, required this.controller, required this.closingId});
  final AppController controller;
  final String closingId;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final rec = c.data.closings[closingId];
        if (rec == null) return const Scaffold(body: Center(child: Text('غير موجود')));
        final s = ClosingSummary.fromJson(rec.summary);
        final isDay = rec.kind == ClosingKind.day;
        final shift = isDay ? null : c.data.shifts[rec.refId];
        final title = isDay ? 'تقفيل يوم ${dateText(s.openedAt)}' : 'تقفيل شيفت ${shift?.name ?? s.title}';
        final canReopen = !rec.superseded;
        return Scaffold(
          appBar: AppBar(title: Text(title), actions: [
            IconButton(
              tooltip: 'معاينة ومشاركة',
              icon: const Icon(Icons.share),
              onPressed: () => previewAndShare(context, c, title: title, text: closingText(s, cafeName: c.cafeName, currency: c.currency)),
            ),
          ]),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(Tk.s16),
              children: [
                if (rec.superseded)
                  Panel(
                    color: Tk.warnSoft,
                    child: Text('تمت إعادة فتح هذا الإقفال في ${dateTimeText(rec.reopenedAt ?? rec.createdAt)}. السبب: ${rec.reopenReason ?? ''}'),
                  ),
                if (rec.superseded) const SizedBox(height: Tk.s12),
                Text('تم الإقفال في ${dateTimeText(rec.createdAt)} - عدد العمليات المحسوبة: ${rec.txIds.length}', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: Tk.s12),
                SummaryView(s: s, currency: c.currency),
                if (canReopen) ...[
                  const SizedBox(height: Tk.s24),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final reason = await askReason(context, title: 'سبب إعادة الفتح', confirm: 'إعادة الفتح');
                      if (reason == null || !context.mounted) return;
                      final ok = await c.run(
                        context,
                        () => isDay ? c.book.reopenDay(rec.refId, reason: reason) : c.book.reopenShift(rec.refId, reason: reason),
                        success: 'تمت إعادة الفتح، الإقفال القديم محفوظ في السجل',
                      );
                      if (ok && context.mounted) Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.lock_open),
                    label: Text(isDay ? 'إعادة فتح اليوم' : 'إعادة فتح الشيفت'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
