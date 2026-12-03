import 'package:flutter/material.dart';

import '../domain/models.dart';
import '../domain/money.dart';
import '../domain/reports.dart';
import 'closing_screens.dart';
import 'controller.dart';
import 'daybook_screen.dart';
import 'tokens.dart';
import 'tx_flow.dart';
import 'widgets.dart';

/// The home of the daily cycle: open the day, record fast, run shifts, close.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.controller, required this.goTo});
  final AppController controller;

  /// Switches the bottom navigation tab: 1 accounts, 2 team, 3 shortages.
  final void Function(int tab, {int? sub}) goTo;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final day = controller.data.openDay;
        return ListView(
          padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s12, Tk.s16, 96),
          children: [
            if (day == null) OpenDayCard(controller: controller) else _OpenDay(controller: controller, day: day, goTo: goTo),
          ],
        );
      },
    );
  }
}

class OpenDayCard extends StatefulWidget {
  const OpenDayCard({super.key, required this.controller});
  final AppController controller;

  @override
  State<OpenDayCard> createState() => _OpenDayCardState();
}

class _OpenDayCardState extends State<OpenDayCard> {
  final _cash = TextEditingController();
  String? _custodian;
  String? _error;
  bool _busy = false;

  AppController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    final closed = c.data.days.values.where((d) => !d.isOpen && d.countedCash != null).toList()
      ..sort((a, b) => (b.closedAt ?? b.openedAt).compareTo(a.closedAt ?? a.openedAt));
    if (closed.isNotEmpty) {
      _cash.text = formatMoney(closed.first.countedCash!).replaceAll(',', '');
      _custodian = closed.first.custodianId;
    }
  }

  @override
  void dispose() {
    _cash.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final cents = _cash.text.trim().isEmpty ? 0 : parseMoney(_cash.text);
    if (cents == null) {
      setState(() => _error = 'اكتب مبلغًا صحيحًا');
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    final ok = await c.run(context, () async {
      await c.book.openDay(openingCash: cents, custodianId: _custodian);
    }, success: 'تم فتح اليوم');
    if (mounted && !ok) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final th = Theme.of(context).textTheme;
    final employees = c.data.employees.values.where((e) => e.active).toList();
    final lastClosed = c.data.days.values.where((d) => !d.isOpen).isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: Tk.s16),
        Text('ابدأ يوم جديد', style: th.headlineSmall),
        const SizedBox(height: Tk.s4),
        Text('اليوم يبدأ وينتهي لما تقول أنت، مش عند منتصف الليل.', style: th.bodySmall),
        const SizedBox(height: Tk.s16),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AmountField(
              controller: _cash,
              label: 'رصيد بداية الدرج',
              helper: _error ?? (lastClosed ? 'مقترح من آخر عدّ في آخر يوم مقفول، عدّله لو مختلف' : 'اكتب النقدية الموجودة في الدرج الآن (ممكن صفر)'),
            ),
            const SizedBox(height: Tk.s12),
            PickerField<Employee>(
              label: 'مسؤول العهدة (اختياري)',
              value: c.data.employees[_custodian],
              items: employees,
              labelOf: (e) => e.name,
              allowNone: true,
              noneLabel: 'بدون تحديد',
              onChanged: (e) => setState(() => _custodian = e?.id),
            ),
            const SizedBox(height: Tk.s16),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(onPressed: _busy ? null : _open, icon: const Icon(Icons.wb_sunny_outlined), label: const Text('فتح اليوم')),
            ),
          ]),
        ),
        const SizedBox(height: Tk.s16),
        Panel(
          color: Tk.sunken,
          child: Row(children: [
            const Icon(Icons.info_outline, color: Tk.inkSoft),
            const SizedBox(width: Tk.s12),
            Expanded(child: Text('لا يمكن تسجيل عمليات قبل فتح اليوم. الفتح خطوة واحدة بدون أسئلة كثيرة.', style: th.bodySmall)),
          ]),
        ),
      ],
    );
  }
}

class _OpenDay extends StatelessWidget {
  const _OpenDay({required this.controller, required this.day, required this.goTo});
  final AppController controller;
  final OperatingDay day;
  final void Function(int tab, {int? sub}) goTo;

  AppController get c => controller;

  @override
  Widget build(BuildContext context) {
    final data = c.data;
    final th = Theme.of(context).textTheme;
    final dayTxs = data.txsOfDay(day.id);
    final totals = Totals.of(dayTxs);
    final expected = day.openingCash + totals.cash.netCash;
    final bal = Balances.of(data.activeTxs);
    final att = data.attendance.values.where((a) => a.dayId == day.id).toList();
    final present = att.where((a) => a.status == AttendanceStatus.present).map((a) => a.employeeId).toSet().length;
    final absent = att.where((a) => a.status == AttendanceStatus.absent).map((a) => a.employeeId).toSet().length;
    final shortages = data.shortages.values.where((s) => s.status != ShortageStatus.bought).length;
    final supplierOwed = bal.suppliers.values.where((v) => v > 0).fold<int>(0, (a, b) => a + b);
    final customerOwed = bal.customers.values.where((v) => v > 0).fold<int>(0, (a, b) => a + b);
    final shifts = data.shiftsOfDay(day.id);
    final recent = Reports.dayBook(data, day.id).reversed.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StatusPill('اليوم مفتوح منذ ${timeText(day.openedAt)} (${dateText(day.openedAt)})', icon: Icons.wb_sunny_outlined, tone: Tone.good),
        const SizedBox(height: Tk.s12),
        Panel(
          color: Tk.brandSoft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LabeledMoney(
              label: 'النقدية المتوقعة في الدرج الآن',
              value: expected,
              currency: c.currency,
              big: true,
              hint: 'رصيد البداية ${formatMoney(day.openingCash)} + الداخل ${formatMoney(totals.cash.cashIn)} - الخارج ${formatMoney(totals.cash.cashOut)}',
            ),
          ]),
        ),
        const SizedBox(height: Tk.s12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: _StatCard(
              icon: Icons.groups_outlined,
              title: 'العمال',
              value: 'حضور $present - غياب $absent',
              hint: 'اضغط لتسجيل الحضور',
              onTap: () => goTo(2),
            ),
          ),
          const SizedBox(width: Tk.s12),
          Expanded(
            child: _StatCard(
              icon: Icons.shopping_basket_outlined,
              title: 'النواقص',
              value: '$shortages صنف',
              hint: 'مطلوب شراؤها',
              onTap: () => goTo(3),
            ),
          ),
        ]),
        const SizedBox(height: Tk.s12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: _StatCard(
              icon: Icons.north_east,
              title: 'اللي عليك',
              money: supplierOwed,
              currency: c.currency,
              hint: 'فلوس علينا للموردين',
              onTap: () => goTo(1, sub: 1),
            ),
          ),
          const SizedBox(width: Tk.s12),
          Expanded(
            child: _StatCard(
              icon: Icons.south_west,
              title: 'اللي لك برة',
              money: customerOwed,
              currency: c.currency,
              hint: 'فلوس لنا عند العملاء',
              onTap: () => goTo(1, sub: 0),
            ),
          ),
        ]),
        const SectionTitle('سجّل عملية'),
        QuickActions(controller: c),
        SectionTitle(
          'الشيفتات',
          trailing: TextButton.icon(onPressed: () => openShiftSheet(context, c), icon: const Icon(Icons.add), label: const Text('افتح شيفت')),
        ),
        if (shifts.isEmpty)
          Panel(
            color: Tk.sunken,
            child: Text('لا توجد شيفتات اليوم. يمكنك التسجيل بدون شيفت، أو افتح شيفت لتحصل على عهدة وإقفال مستقل لكل شيفت.', style: th.bodySmall),
          )
        else
          for (final s in shifts) Padding(padding: const EdgeInsets.only(bottom: Tk.s8), child: _ShiftCard(controller: c, shift: s)),
        SectionTitle(
          'آخر العمليات',
          trailing: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DayBookScreen(controller: c, dayId: day.id))),
            child: const Text('دفتر اليومية'),
          ),
        ),
        if (recent.isEmpty)
          const Panel(child: Text('لا توجد عمليات بعد. اضغط على أي زر من الأزرار السريعة لتبدأ.'))
        else
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: Tk.s4),
            child: Column(children: [for (final t in recent) TxRow(controller: c, tx: t)]),
          ),
        const SizedBox(height: Tk.s24),
        SizedBox(
          height: 56,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Tk.ink),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => CloseScreen(controller: c, kind: ClosingKind.day, refId: day.id),
            )),
            icon: const Icon(Icons.lock_outline),
            label: const Text('قفل اليوم'),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.title, this.value, this.money, this.currency = 'جنيه', required this.hint, required this.onTap});
  final IconData icon;
  final String title;
  final String? value;
  final int? money;
  final String currency;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final th = Theme.of(context).textTheme;
    return Panel(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 20, color: Tk.brand),
          const SizedBox(width: Tk.s8),
          Expanded(child: Text(title, style: th.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: Tk.s8),
        if (money != null) Money(money!, currency: currency, style: th.titleLarge) else Text(value ?? '', style: th.titleMedium),
        const SizedBox(height: 2),
        Text(hint, style: th.bodySmall),
      ]),
    );
  }
}

class _ShiftCard extends StatelessWidget {
  const _ShiftCard({required this.controller, required this.shift});
  final AppController controller;
  final ShiftSession shift;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final txs = c.data.txs.values.where((t) => t.shiftId == shift.id);
    final net = Totals.of(txs).cash.netCash;
    final expected = shift.openingCash + net;
    final custodian = c.data.employees[shift.custodianId]?.name;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(shift.name, style: Theme.of(context).textTheme.titleMedium)),
          StatusPill(shift.isOpen ? 'مفتوح' : 'مقفول', icon: shift.isOpen ? Icons.play_circle_outline : Icons.lock_outline, tone: shift.isOpen ? Tone.good : Tone.neutral),
        ]),
        Text('بدأ ${timeText(shift.startedAt)}${custodian == null ? '' : ' - العهدة: $custodian'}', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: Tk.s8),
        Row(children: [
          Expanded(child: LabeledMoney(label: 'المتوقع في الدرج', value: expected, currency: c.currency, hint: 'بداية ${formatMoney(shift.openingCash)}')),
          if (!shift.isOpen && shift.countedCash != null)
            Expanded(child: LabeledMoney(label: 'الفعلي بعد العد', value: shift.countedCash!, currency: c.currency, hint: 'الفرق ${formatMoney(shift.countedCash! - expected)}')),
        ]),
        const SizedBox(height: Tk.s8),
        if (shift.isOpen)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => CloseScreen(controller: c, kind: ClosingKind.shift, refId: shift.id),
              )),
              icon: const Icon(Icons.lock_outline),
              label: const Text('قفل الشيفت'),
            ),
          )
        else
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () {
                final rec = c.data.activeClosing(ClosingKind.shift, shift.id);
                if (rec != null) {
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ClosingDetailScreen(controller: c, closingId: rec.id)));
                }
              },
              icon: const Icon(Icons.receipt_long),
              label: const Text('عرض الملخص'),
            ),
          ),
      ]),
    );
  }
}

Future<void> openShiftSheet(BuildContext context, AppController c) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: OpenShiftForm(controller: c),
    ),
  );
}

class OpenShiftForm extends StatefulWidget {
  const OpenShiftForm({super.key, required this.controller});
  final AppController controller;

  @override
  State<OpenShiftForm> createState() => _OpenShiftFormState();
}

class _OpenShiftFormState extends State<OpenShiftForm> {
  final _name = TextEditingController();
  final _cash = TextEditingController();
  String? _defId;
  String? _custodian;
  final Set<String> _participants = {};
  bool _busy = false;
  String? _error;

  AppController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    final day = c.data.openDay;
    if (day != null) {
      final shifts = c.data.shiftsOfDay(day.id);
      final closed = shifts.where((s) => !s.isOpen && s.countedCash != null).toList();
      final start = closed.isNotEmpty ? closed.last.countedCash! : day.openingCash;
      _cash.text = formatMoney(start).replaceAll(',', '');
    }
    final defs = c.profile?.shiftDefs ?? const <ShiftDef>[];
    if (defs.isNotEmpty) _defId = defs.first.id;
  }

  @override
  void dispose() {
    _name.dispose();
    _cash.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final cents = _cash.text.trim().isEmpty ? 0 : parseMoney(_cash.text);
    if (cents == null) {
      setState(() => _error = 'اكتب مبلغًا صحيحًا');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await c.run(context, () async {
      await c.book.openShift(
        openingCash: cents,
        defId: _name.text.trim().isEmpty ? _defId : null,
        name: _name.text.trim().isEmpty ? null : _name.text,
        custodianId: _custodian,
        participantIds: _participants.toList(),
      );
    }, success: 'تم فتح الشيفت');
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final defs = c.profile?.shiftDefs ?? const <ShiftDef>[];
    final employees = c.data.employees.values.where((e) => e.active).toList();
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 0, Tk.s16, Tk.s16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('فتح شيفت', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: Tk.s12),
          if (defs.isNotEmpty) ...[
            Text('اختر الشيفت', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: Tk.s8),
            Wrap(spacing: Tk.s8, children: [
              for (final d in defs)
                ChoiceChip(label: Text(d.name), selected: _defId == d.id && _name.text.isEmpty, onSelected: (_) => setState(() {
                      _defId = d.id;
                      _name.clear();
                    })),
            ]),
            const SizedBox(height: Tk.s12),
          ],
          TextField(
            controller: _name,
            decoration: fieldDecoration(defs.isEmpty ? 'اسم الشيفت' : 'أو اكتب اسم شيفت مختلف (اختياري)', hint: 'مثال: الصباحي'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: Tk.s12),
          AmountField(controller: _cash, label: 'رصيد بداية الشيفت', helper: _error ?? 'مقترح من نهاية الشيفت السابق'),
          const SizedBox(height: Tk.s12),
          PickerField<Employee>(
            label: 'مسؤول العهدة (اختياري)',
            value: c.data.employees[_custodian],
            items: employees,
            labelOf: (e) => e.name,
            allowNone: true,
            noneLabel: 'بدون تحديد',
            onChanged: (e) => setState(() => _custodian = e?.id),
          ),
          if (employees.isNotEmpty) ...[
            const SizedBox(height: Tk.s12),
            Text('الموظفون المشاركون', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: Tk.s8),
            Wrap(spacing: Tk.s8, runSpacing: Tk.s4, children: [
              for (final e in employees)
                FilterChip(
                  label: Text(e.name),
                  selected: _participants.contains(e.id),
                  onSelected: (v) => setState(() => v ? _participants.add(e.id) : _participants.remove(e.id)),
                ),
            ]),
          ],
          const SizedBox(height: Tk.s16),
          SizedBox(width: double.infinity, height: 52, child: FilledButton(onPressed: _busy ? null : _save, child: const Text('فتح الشيفت'))),
        ]),
      ),
    );
  }
}
