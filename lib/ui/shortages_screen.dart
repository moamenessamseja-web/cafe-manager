import 'package:flutter/material.dart';

import '../domain/labels.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import 'controller.dart';
import 'tokens.dart';
import 'widgets.dart';

/// Shopping list of what the café is running out of. It is NOT stock management: it never changes any amount of money.
class ShortagesScreen extends StatelessWidget {
  const ShortagesScreen({super.key, required this.controller});
  final AppController controller;

  Tone _tone(ShortageStatus s) => s == ShortageStatus.bought ? Tone.good : (s == ShortageStatus.ordered ? Tone.warn : Tone.bad);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final items = c.data.shortages.values.toList()
          ..sort((a, b) {
            final s = a.status.index.compareTo(b.status.index);
            return s != 0 ? s : b.createdAt.compareTo(a.createdAt);
          });
        return ListView(
          padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s16, Tk.s16, 96),
          children: [
            FilledButton.icon(
              onPressed: () => _edit(context, c, null),
              icon: const Icon(Icons.add),
              label: const Text('إضافة ناقص'),
            ),
            const SizedBox(height: Tk.s12),
            if (items.isEmpty)
              const EmptyState(icon: Icons.shopping_basket_outlined, title: 'القائمة فاضية', body: 'اكتب أي صنف قرب يخلص: بن، لبن، سكر، كوبايات...')
            else
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: Tk.s4),
                child: Column(children: [
                  for (final s in items)
                    InfoRow(
                      title: s.name,
                      subtitle: '${formatMoney((s.quantity * 100).round())} ${s.unit}'
                          '${s.supplierId == null ? '' : ' - ${c.data.parties[s.supplierId]?.name ?? ''}'} - ${dateText(s.createdAt)}',
                      trailing: StatusPill(shortageStatusLabel(s.status), tone: _tone(s.status), icon: s.status == ShortageStatus.bought ? Icons.check_circle : (s.status == ShortageStatus.ordered ? Icons.local_shipping : Icons.pending_outlined)),
                      onTap: () => _edit(context, c, s),
                    ),
                ]),
              ),
          ],
        );
      },
    );
  }

  Future<void> _edit(BuildContext context, AppController c, ShortageItem? item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom), child: _ShortageForm(controller: c, item: item)),
    );
  }
}

class _ShortageForm extends StatefulWidget {
  const _ShortageForm({required this.controller, this.item});
  final AppController controller;
  final ShortageItem? item;

  @override
  State<_ShortageForm> createState() => _ShortageFormState();
}

class _ShortageFormState extends State<_ShortageForm> {
  late final TextEditingController _name = TextEditingController(text: widget.item?.name ?? '');
  late final TextEditingController _qty = TextEditingController(text: widget.item == null ? '' : widget.item!.quantity.toString().replaceAll(RegExp(r'\.0$'), ''));
  late final TextEditingController _unit = TextEditingController(text: widget.item?.unit ?? '');
  String? _supplier;
  late ShortageStatus _status = widget.item?.status ?? ShortageStatus.notDone;
  String? _error;

  static const _units = ['كجم', 'لتر', 'قطعة', 'علبة', 'كيس'];

  AppController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    _supplier = widget.item?.supplierId;
  }

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _unit.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final q = parseQuantity(_qty.text);
    if (_name.text.trim().isEmpty || q == null) {
      setState(() => _error = 'اكتب اسم الصنف والكمية (رقم أكبر من صفر)');
      return;
    }
    final item = widget.item;
    final ok = await c.run(context, () async {
      if (item == null) {
        await c.book.addShortage(name: _name.text, quantity: q, unit: _unit.text, supplierId: _supplier);
      } else {
        await c.book.updateShortage(item.id, name: _name.text, quantity: q, unit: _unit.text, supplierId: _supplier, clearSupplier: _supplier == null, status: _status);
      }
    }, success: item == null ? 'تمت إضافة الصنف' : 'تم الحفظ');
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final suppliers = c.data.parties.values.where((p) => p.kind == PartyKind.supplier && p.active).toList();
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 0, Tk.s16, Tk.s16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.item == null ? 'ناقص جديد' : 'تعديل الصنف', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: Tk.s12),
          TextField(controller: _name, decoration: fieldDecoration('اسم الصنف', hint: 'مثال: بن')),
          const SizedBox(height: Tk.s12),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _qty,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textDirection: TextDirection.ltr,
                decoration: fieldDecoration('الكمية'),
              ),
            ),
            const SizedBox(width: Tk.s12),
            Expanded(child: TextField(controller: _unit, decoration: fieldDecoration('الوحدة', hint: 'كجم'))),
          ]),
          const SizedBox(height: Tk.s8),
          Wrap(spacing: Tk.s8, children: [for (final u in _units) ActionChip(label: Text(u), onPressed: () => setState(() => _unit.text = u))]),
          const SizedBox(height: Tk.s12),
          PickerField<Party>(
            label: 'المورد المعتاد (اختياري)',
            value: c.data.parties[_supplier],
            items: suppliers,
            labelOf: (p) => p.name,
            allowNone: true,
            onChanged: (p) => setState(() => _supplier = p?.id),
          ),
          if (widget.item != null) ...[
            const SizedBox(height: Tk.s12),
            Wrap(spacing: Tk.s8, children: [
              for (final s in ShortageStatus.values) ChoiceChip(label: Text(shortageStatusLabel(s)), selected: _status == s, onSelected: (_) => setState(() => _status = s)),
            ]),
          ],
          if (_error != null) Padding(padding: const EdgeInsets.only(top: Tk.s8), child: Text(_error!, style: const TextStyle(color: Tk.bad))),
          const SizedBox(height: Tk.s16),
          Row(children: [
            Expanded(child: SizedBox(height: 52, child: FilledButton(onPressed: _save, child: const Text('حفظ')))),
            if (widget.item != null) ...[
              const SizedBox(width: Tk.s12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: Tk.bad, minimumSize: const Size(0, 52)),
                onPressed: () async {
                  final ok = await askConfirm(context, title: 'حذف الصنف؟', body: 'سيتم حذفه من قائمة النواقص (لا يؤثر على أي حساب).', confirm: 'حذف', danger: true);
                  if (!ok || !context.mounted) return;
                  final done = await c.run(context, () => c.book.removeShortage(widget.item!.id), success: 'تم الحذف');
                  if (done && context.mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('حذف'),
              ),
            ],
          ]),
        ]),
      ),
    );
  }
}
