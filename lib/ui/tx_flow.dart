import 'package:flutter/material.dart';

import '../domain/labels.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../domain/reports.dart';
import 'controller.dart';
import 'tokens.dart';
import 'widgets.dart';

IconData txIcon(TxType t) {
  switch (t) {
    case TxType.cashSale:
      return Icons.point_of_sale;
    case TxType.creditSale:
      return Icons.receipt_long;
    case TxType.customerCollection:
      return Icons.payments;
    case TxType.supplierDelivery:
      return Icons.local_shipping;
    case TxType.supplierPayment:
      return Icons.outbox;
    case TxType.advanceGiven:
      return Icons.request_quote;
    case TxType.advanceRepaid:
      return Icons.assignment_return;
    case TxType.salaryPaid:
      return Icons.badge;
    case TxType.expense:
      return Icons.receipt;
    case TxType.otherCashIn:
      return Icons.add_card;
    case TxType.otherCashOut:
      return Icons.remove_circle_outline;
  }
}

/// The most frequent operations first.
const List<TxType> quickTypes = [
  TxType.cashSale,
  TxType.expense,
  TxType.creditSale,
  TxType.supplierDelivery,
  TxType.supplierPayment,
  TxType.customerCollection,
  TxType.advanceGiven,
  TxType.advanceRepaid,
  TxType.salaryPaid,
  TxType.otherCashIn,
  TxType.otherCashOut,
];

/// Row of quick-action buttons. Opening the form directly saves one step.
class QuickActions extends StatelessWidget {
  const QuickActions({super.key, required this.controller, this.types = quickTypes});
  final AppController controller;
  final List<TxType> types;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Tk.s8,
      runSpacing: Tk.s8,
      children: [
        for (final t in types)
          ActionChip(
            avatar: Icon(txIcon(t), size: 18, color: Tk.brand),
            label: Text(txTypeLabel(t)),
            backgroundColor: Tk.brandSoft,
            side: BorderSide.none,
            labelPadding: const EdgeInsets.symmetric(horizontal: Tk.s4, vertical: Tk.s8),
            onPressed: () => openTxForm(context, controller, type: t),
          ),
      ],
    );
  }
}

Future<void> openTxForm(
  BuildContext context,
  AppController c, {
  required TxType type,
  FinTx? editing,
  String? partyId,
  String? employeeId,
}) async {
  if (c.data.openDay == null && editing == null) {
    final messenger = ScaffoldMessenger.of(context);
    toast(messenger, 'افتح اليوم أولًا قبل تسجيل العملية', error: true);
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => TxFormScreen(controller: c, type: type, editing: editing, partyId: partyId, employeeId: employeeId),
  ));
}

class TxFormScreen extends StatefulWidget {
  const TxFormScreen({super.key, required this.controller, required this.type, this.editing, this.partyId, this.employeeId});
  final AppController controller;
  final TxType type;
  final FinTx? editing;
  final String? partyId;
  final String? employeeId;

  @override
  State<TxFormScreen> createState() => _TxFormScreenState();
}

class _TxFormScreenState extends State<TxFormScreen> {
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late final TextEditingController _category;
  final _reason = TextEditingController();
  String? _partyId;
  String? _employeeId;
  String? _shiftId;
  String? _error;
  bool _busy = false;

  AppController get c => widget.controller;
  TxType get type => widget.type;

  static const _expenseHints = ['غاز', 'كهرباء', 'مياه', 'إيجار', 'صيانة', 'نظافة', 'مواصلات'];

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _amount = TextEditingController(text: e == null ? '' : formatMoney(e.amount).replaceAll(',', ''));
    _note = TextEditingController(text: e?.note ?? '');
    _category = TextEditingController(text: e?.category ?? '');
    _partyId = e?.partyId ?? widget.partyId;
    _employeeId = e?.employeeId ?? widget.employeeId;
    _shiftId = e?.shiftId;
    if (e == null) {
      final open = _openShifts();
      if (open.length == 1) _shiftId = open.first.id;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _category.dispose();
    _reason.dispose();
    super.dispose();
  }

  List<ShiftSession> _openShifts() {
    final day = c.data.openDay;
    if (day == null) return const [];
    return c.data.shiftsOfDay(day.id).where((s) => s.isOpen).toList();
  }

  List<Party> _parties(PartyKind k) => c.data.parties.values.where((p) => p.kind == k && p.active).toList()
    ..sort((a, b) => a.name.compareTo(b.name));

  Future<Party?> _addParty(PartyKind kind) async {
    final name = await askText(context, title: kind == PartyKind.customer ? 'عميل جديد' : 'مورد جديد', label: 'الاسم');
    if (name == null || name.isEmpty || !mounted) return null;
    Party? created;
    await c.run(context, () async {
      created = await c.book.addParty(kind: kind, name: name);
    });
    return created;
  }

  Future<Employee?> _addEmployee() async {
    final name = await askText(context, title: 'موظف جديد', label: 'الاسم');
    if (name == null || name.isEmpty || !mounted) return null;
    Employee? created;
    await c.run(context, () async {
      created = await c.book.addEmployee(name: name);
    });
    return created;
  }

  Future<void> _save() async {
    final cents = parseMoney(_amount.text);
    if (cents == null || cents <= 0) {
      setState(() => _error = 'اكتب مبلغًا صحيحًا أكبر من صفر (مثال: 250 أو 12.5)');
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    final e = widget.editing;
    final ok = await c.run(
      context,
      () async {
        if (e == null) {
          await c.book.recordTx(
            type: type,
            amount: cents,
            partyId: _partyId,
            employeeId: _employeeId,
            shiftId: _shiftId,
            category: _category.text,
            note: _note.text,
          );
        } else {
          await c.book.amendTx(
            e.id,
            type: type,
            amount: cents,
            reason: _reason.text,
            partyId: _partyId,
            employeeId: _employeeId,
            shiftId: _shiftId,
            category: _category.text,
            note: _note.text,
          );
        }
      },
      success: e == null ? 'تم تسجيل ${txTypeLabel(type)}' : 'تم تعديل العملية',
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _busy = false);
    }
  }

  /// A short sentence about the current balance of the chosen person, so the amount is not typed blind.
  String? _balanceHint() {
    final bal = Balances.of(c.data.activeTxs, excludeTxId: widget.editing?.id);
    switch (type) {
      case TxType.customerCollection:
      case TxType.creditSale:
        final id = _partyId;
        if (id == null) return null;
        return 'المتبقي لنا عنده الآن: ${formatMoney(bal.customers[id] ?? 0)} ${c.currency}';
      case TxType.supplierPayment:
      case TxType.supplierDelivery:
        final id = _partyId;
        if (id == null) return null;
        return 'المتبقي علينا له الآن: ${formatMoney(bal.suppliers[id] ?? 0)} ${c.currency}';
      case TxType.advanceRepaid:
      case TxType.advanceGiven:
        final id = _employeeId;
        if (id == null) return null;
        return 'السلفة المتبقية عليه الآن: ${formatMoney(bal.advances[id] ?? 0)} ${c.currency}';
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cp = type.counterparty;
    final shifts = _openShifts();
    final hint = _balanceHint();
    final editing = widget.editing != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'تعديل: ${txTypeLabel(type)}' : txTypeLabel(type))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Tk.s16),
          children: [
            AmountField(controller: _amount, label: 'المبلغ', autofocus: !editing, helper: _error ?? 'اكتب المبلغ بالأرقام'),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: Tk.s4), child: Text(_error!, style: const TextStyle(color: Tk.bad))),
            const SizedBox(height: Tk.s16),
            if (cp == Counterparty.customer)
              PickerField<Party>(
                label: 'العميل',
                value: c.data.parties[_partyId],
                items: _parties(PartyKind.customer),
                labelOf: (p) => p.name,
                onChanged: (p) => setState(() => _partyId = p?.id),
                onAdd: () => _addParty(PartyKind.customer),
                addLabel: 'إضافة عميل جديد',
              ),
            if (cp == Counterparty.supplier)
              PickerField<Party>(
                label: 'المورد',
                value: c.data.parties[_partyId],
                items: _parties(PartyKind.supplier),
                labelOf: (p) => p.name,
                onChanged: (p) => setState(() => _partyId = p?.id),
                onAdd: () => _addParty(PartyKind.supplier),
                addLabel: 'إضافة مورد جديد',
              ),
            if (cp == Counterparty.employee)
              PickerField<Employee>(
                label: 'الموظف',
                value: c.data.employees[_employeeId],
                items: c.data.employees.values.where((e) => e.active).toList(),
                labelOf: (e) => e.name,
                onChanged: (e) => setState(() => _employeeId = e?.id),
                onAdd: _addEmployee,
                addLabel: 'إضافة موظف جديد',
              ),
            if (hint != null)
              Padding(
                padding: const EdgeInsets.only(top: Tk.s8),
                child: Row(children: [
                  const Icon(Icons.info_outline, size: 18, color: Tk.inkSoft),
                  const SizedBox(width: Tk.s8),
                  Expanded(child: Text(hint, style: Theme.of(context).textTheme.bodySmall)),
                ]),
              ),
            if (type == TxType.expense) ...[
              const SizedBox(height: Tk.s16),
              TextField(controller: _category, decoration: fieldDecoration('نوع المصروف', hint: 'مثال: غاز')),
              const SizedBox(height: Tk.s8),
              Wrap(spacing: Tk.s8, runSpacing: Tk.s4, children: [
                for (final h in _expenseHints)
                  ChoiceChip(label: Text(h), selected: _category.text == h, onSelected: (_) => setState(() => _category.text = h)),
              ]),
            ],
            if (shifts.isNotEmpty) ...[
              const SizedBox(height: Tk.s16),
              Text('الشيفت', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: Tk.s8),
              Wrap(spacing: Tk.s8, runSpacing: Tk.s4, children: [
                ChoiceChip(label: const Text('غير مرتبط بشيفت'), selected: _shiftId == null, onSelected: (_) => setState(() => _shiftId = null)),
                for (final s in shifts)
                  ChoiceChip(label: Text(s.name), selected: _shiftId == s.id, onSelected: (_) => setState(() => _shiftId = s.id)),
              ]),
            ],
            const SizedBox(height: Tk.s16),
            TextField(controller: _note, decoration: fieldDecoration('ملاحظة (اختياري)'), maxLines: 2),
            if (editing) ...[
              const SizedBox(height: Tk.s16),
              TextField(controller: _reason, decoration: fieldDecoration('سبب التعديل (مطلوب)'), maxLines: 2),
              const SizedBox(height: Tk.s4),
              Text('العملية الأصلية تبقى محفوظة في السجل مع سبب التعديل.', style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: Tk.s24),
            SizedBox(
              height: 56,
              child: FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.check),
                label: Text(editing ? 'حفظ التعديل' : 'حفظ'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
