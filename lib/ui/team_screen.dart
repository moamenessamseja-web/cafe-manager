import 'package:flutter/material.dart';

import '../domain/labels.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../domain/report_text.dart';
import '../domain/reports.dart';
import 'controller.dart';
import 'share.dart';
import 'tokens.dart';
import 'tx_flow.dart';
import 'widgets.dart';

class TeamScreen extends StatelessWidget {
  const TeamScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final day = c.data.openDay;
        final emps = c.data.employees.values.where((e) => e.active).toList()..sort((a, b) => a.name.compareTo(b.name));
        final bal = Balances.of(c.data.activeTxs);
        return ListView(
          padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s16, Tk.s16, 96),
          children: [
            Panel(
              color: Tk.brandSoft,
              child: LabeledMoney(label: 'إجمالي السلف المتبقية على العاملين', value: bal.advancesTotal, currency: c.currency, big: true, hint: 'سلف تم صرفها ولم يتم ردها بعد'),
            ),
            const SizedBox(height: Tk.s12),
            FilledButton.tonalIcon(
              onPressed: () async {
                final name = await askText(context, title: 'موظف جديد', label: 'الاسم');
                if (name == null || name.isEmpty || !context.mounted) return;
                await c.run(context, () async {
                  await c.book.addEmployee(name: name);
                }, success: 'تمت إضافة الموظف');
              },
              icon: const Icon(Icons.person_add_alt),
              label: const Text('إضافة موظف'),
            ),
            if (day == null && emps.isNotEmpty)
              const Padding(padding: EdgeInsets.only(top: Tk.s12), child: Text('افتح اليوم لتسجيل الحضور والغياب.')),
            const SizedBox(height: Tk.s12),
            if (emps.isEmpty)
              const EmptyState(icon: Icons.groups_outlined, title: 'لا يوجد موظفون بعد', body: 'أضف العاملين لتسجل حضورهم وسلفهم.')
            else
              for (final e in emps)
                Padding(
                  padding: const EdgeInsets.only(bottom: Tk.s8),
                  child: _EmployeeCard(controller: c, employee: e, advance: bal.advances[e.id] ?? 0, day: day),
                ),
          ],
        );
      },
    );
  }
}

class _EmployeeCard extends StatelessWidget {
  const _EmployeeCard({required this.controller, required this.employee, required this.advance, required this.day});
  final AppController controller;
  final Employee employee;
  final int advance;
  final OperatingDay? day;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    AttendanceStatus? today;
    if (day != null) {
      for (final a in c.data.attendance.values) {
        if (a.dayId == day!.id && a.employeeId == employee.id && a.shiftId == null) today = a.status;
      }
    }
    return Panel(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EmployeeDetailScreen(controller: c, employeeId: employee.id))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(employee.name, style: Theme.of(context).textTheme.titleMedium),
              if (employee.role.isNotEmpty) Text(employee.role, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Money(advance, currency: c.currency, style: Theme.of(context).textTheme.titleMedium),
            Text('سلفة متبقية', style: Theme.of(context).textTheme.bodySmall),
          ]),
        ]),
        if (day != null) ...[
          const SizedBox(height: Tk.s8),
          Row(children: [
            for (final s in AttendanceStatus.values)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: Tk.s8),
                child: ChoiceChip(
                  avatar: Icon(s == AttendanceStatus.present ? Icons.check : Icons.close, size: 18),
                  label: Text(attendanceLabel(s)),
                  selected: today == s,
                  onSelected: (_) => c.run(context, () async {
                    await c.book.markAttendance(employeeId: employee.id, status: s);
                  }),
                ),
              ),
          ]),
        ],
      ]),
    );
  }
}

class EmployeeDetailScreen extends StatelessWidget {
  const EmployeeDetailScreen({super.key, required this.controller, required this.employeeId});
  final AppController controller;
  final String employeeId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final e = c.data.employees[employeeId];
        if (e == null) return const Scaffold(body: Center(child: Text('غير موجود')));
        final now = c.book.now;
        final st = Statement.build(c.data,
            subject: StatementSubject.employee, id: e.id, from: DateTime.utc(2000), to: now.add(const Duration(days: 1)), issuedAt: now);
        final att = c.data.attendance.values.where((a) => a.employeeId == e.id).toList();
        final presentDays = att.where((a) => a.status == AttendanceStatus.present).map((a) => a.dayId).toSet().length;
        final absentDays = att.where((a) => a.status == AttendanceStatus.absent).map((a) => a.dayId).toSet().length;
        final th = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(title: Text(e.name), actions: [
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'edit') {
                  final name = await askText(context, title: 'تعديل الاسم', label: 'الاسم');
                  if (name == null || name.isEmpty || !context.mounted) return;
                  await c.run(context, () async {
                    await c.book.updateEmployee(e.id, name: name);
                  }, success: 'تم الحفظ');
                } else if (v == 'role') {
                  final role = await askText(context, title: 'الوظيفة', label: 'الوظيفة');
                  if (role == null || !context.mounted) return;
                  await c.run(context, () async {
                    await c.book.updateEmployee(e.id, role: role);
                  }, success: 'تم الحفظ');
                } else if (v == 'phone') {
                  final phone = await askText(context, title: 'رقم الهاتف', label: 'الهاتف');
                  if (phone == null || !context.mounted) return;
                  await c.run(context, () async {
                    await c.book.updateEmployee(e.id, phone: phone);
                  }, success: 'تم الحفظ');
                } else if (v == 'stop') {
                  final ok = await askConfirm(context, title: 'إيقاف ${e.name}؟', body: 'سيختفي من قوائم الحضور لكن سجله وسلفه تبقى محفوظة.', confirm: 'إيقاف');
                  if (!ok || !context.mounted) return;
                  final done = await c.run(context, () async {
                    await c.book.updateEmployee(e.id, active: false);
                  }, success: 'تم إيقاف الموظف');
                  if (done && context.mounted) Navigator.of(context).pop();
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('تعديل الاسم')),
                PopupMenuItem(value: 'role', child: Text('الوظيفة')),
                PopupMenuItem(value: 'phone', child: Text('رقم الهاتف')),
                PopupMenuItem(value: 'stop', child: Text('إيقاف عن العمل')),
              ],
            ),
          ]),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(Tk.s16),
              children: [
                Panel(
                  color: Tk.brandSoft,
                  child: LabeledMoney(label: 'السلفة المتبقية على ${e.name}', value: st.closing, currency: c.currency, big: true, hint: 'سلف تم صرفها ناقص ما تم رده'),
                ),
                const SizedBox(height: Tk.s12),
                Text('${e.role.isEmpty ? 'بدون وظيفة محددة' : e.role}${(e.phone ?? '').isEmpty ? '' : ' - ${e.phone}'}', style: th.bodySmall),
                const SizedBox(height: Tk.s12),
                Wrap(spacing: Tk.s8, runSpacing: Tk.s8, children: [
                  for (final t in const [TxType.advanceGiven, TxType.advanceRepaid, TxType.salaryPaid])
                    FilledButton.tonalIcon(
                      onPressed: () => openTxForm(context, c, type: t, employeeId: e.id),
                      icon: Icon(txIcon(t)),
                      label: Text(txTypeLabel(t)),
                    ),
                ]),
                const SectionTitle('الحضور'),
                Panel(child: Text('أيام حضور مسجلة: $presentDays - أيام غياب مسجلة: $absentDays', style: th.bodyLarge)),
                const SectionTitle('كشف الحساب'),
                if (st.lines.isEmpty)
                  const Panel(child: Text('لا توجد سلف أو رواتب مسجلة.'))
                else
                  Panel(
                    padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: Tk.s4),
                    child: Column(children: [
                      for (final l in st.lines.reversed)
                        InfoRow(
                          title: txTypeLabel(l.type),
                          subtitle: dateText(l.at),
                          trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Money(l.amount, currency: c.currency, style: th.titleMedium),
                            Text(l.delta == 0 ? 'لا يغيّر السلفة' : 'السلفة ${formatMoney(l.balanceAfter)}', style: th.bodySmall),
                          ]),
                        ),
                    ]),
                  ),
                const SizedBox(height: Tk.s12),
                Panel(color: Tk.sunken, child: Text(st.sentence(currency: c.currency), style: th.bodyLarge)),
                const SizedBox(height: Tk.s16),
                FilledButton.icon(
                  onPressed: () => previewAndShare(context, c, title: 'كشف حساب ${e.name}', text: statementText(st, cafeName: c.cafeName, currency: c.currency, typeLabel: txTypeLabel)),
                  icon: const Icon(Icons.visibility),
                  label: const Text('معاينة الكشف ومشاركته'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
