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

/// "فلوس لينا" (customers) and "فلوس علينا" (suppliers).
class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key, required this.controller, this.initialTab = 0});
  final AppController controller;
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Column(children: [
        const TabBar(tabs: [Tab(text: 'فلوس لينا'), Tab(text: 'فلوس علينا')]),
        Expanded(
          child: TabBarView(children: [
            PartyList(controller: controller, kind: PartyKind.customer),
            PartyList(controller: controller, kind: PartyKind.supplier),
          ]),
        ),
      ]),
    );
  }
}

class PartyList extends StatelessWidget {
  const PartyList({super.key, required this.controller, required this.kind});
  final AppController controller;
  final PartyKind kind;

  bool get isCustomer => kind == PartyKind.customer;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final bal = Balances.of(c.data.activeTxs);
        final map = isCustomer ? bal.customers : bal.suppliers;
        final parties = c.data.parties.values.where((p) => p.kind == kind && p.active).toList()
          ..sort((a, b) => (map[b.id] ?? 0).compareTo(map[a.id] ?? 0));
        final total = isCustomer ? bal.customersTotal : bal.suppliersTotal;
        return ListView(
          padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s16, Tk.s16, 96),
          children: [
            Panel(
              color: Tk.brandSoft,
              child: LabeledMoney(
                label: isCustomer ? 'إجمالي فلوس لينا عند العملاء' : 'إجمالي فلوس علينا للموردين',
                value: total,
                currency: c.currency,
                big: true,
                hint: isCustomer ? 'مبيعات آجلة لم يتم تحصيلها بعد' : 'بضاعة مستلمة بالأجل لم يتم سدادها بعد',
              ),
            ),
            const SizedBox(height: Tk.s12),
            FilledButton.tonalIcon(
              onPressed: () async {
                final name = await askText(context, title: isCustomer ? 'عميل جديد' : 'مورد جديد', label: 'الاسم');
                if (name == null || name.isEmpty || !context.mounted) return;
                await c.run(context, () async {
                  await c.book.addParty(kind: kind, name: name);
                }, success: 'تمت الإضافة');
              },
              icon: const Icon(Icons.person_add_alt),
              label: Text(isCustomer ? 'إضافة عميل' : 'إضافة مورد'),
            ),
            const SizedBox(height: Tk.s12),
            if (parties.isEmpty)
              EmptyState(
                icon: isCustomer ? Icons.people_outline : Icons.local_shipping_outlined,
                title: isCustomer ? 'لا يوجد عملاء بعد' : 'لا يوجد موردون بعد',
                body: isCustomer ? 'أضف عميلًا لتسجل له مبيعات آجلة وتحصيلات.' : 'أضف مورّدًا لتسجل توريداته وما تدفعه له.',
              )
            else
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: Tk.s4),
                child: Column(children: [
                  for (final p in parties)
                    InfoRow(
                      title: p.name,
                      subtitle: _caption(map[p.id] ?? 0),
                      trailing: Money(map[p.id] ?? 0, currency: c.currency, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: (map[p.id] ?? 0) > 0 ? (isCustomer ? Tk.good : Tk.bad) : Tk.ink)),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PartyDetailScreen(controller: c, partyId: p.id))),
                    ),
                ]),
              ),
          ],
        );
      },
    );
  }

  String _caption(int v) {
    if (v == 0) return 'لا يوجد رصيد';
    if (isCustomer) return v > 0 ? 'لنا عنده' : 'له عندنا (دفع زيادة)';
    return v > 0 ? 'علينا له' : 'لنا عنده (دفعنا زيادة)';
  }
}

class PartyDetailScreen extends StatefulWidget {
  const PartyDetailScreen({super.key, required this.controller, required this.partyId});
  final AppController controller;
  final String partyId;

  @override
  State<PartyDetailScreen> createState() => _PartyDetailScreenState();
}

class _PartyDetailScreenState extends State<PartyDetailScreen> {
  int _days = 0; // 0 = everything

  AppController get c => widget.controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final p = c.data.parties[widget.partyId];
        if (p == null) return const Scaffold(body: Center(child: Text('غير موجود')));
        final isCustomer = p.kind == PartyKind.customer;
        final now = c.book.now;
        final from = _days == 0 ? DateTime.utc(2000) : now.subtract(Duration(days: _days));
        final st = Statement.build(
          c.data,
          subject: isCustomer ? StatementSubject.customer : StatementSubject.supplier,
          id: p.id,
          from: from,
          to: now.add(const Duration(days: 1)),
          issuedAt: now,
        );
        final bal = Balances.of(c.data.activeTxs);
        final current = (isCustomer ? bal.customers[p.id] : bal.suppliers[p.id]) ?? 0;
        final th = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(title: Text(p.name), actions: [
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'edit') {
                  final name = await askText(context, title: 'تعديل الاسم', label: 'الاسم');
                  if (name == null || name.isEmpty || !context.mounted) return;
                  await c.run(context, () async {
                    await c.book.updateParty(p.id, name: name);
                  }, success: 'تم الحفظ');
                } else if (v == 'phone') {
                  final phone = await askText(context, title: 'رقم الهاتف', label: 'الهاتف');
                  if (phone == null || !context.mounted) return;
                  await c.run(context, () async {
                    await c.book.updateParty(p.id, phone: phone);
                  }, success: 'تم الحفظ');
                } else if (v == 'hide') {
                  final ok = await askConfirm(context, title: 'إخفاء ${p.name}؟', body: 'سيختفي من القوائم لكن كل حركاته وكشف حسابه تبقى محفوظة.', confirm: 'إخفاء');
                  if (!ok || !context.mounted) return;
                  final done = await c.run(context, () async {
                    await c.book.updateParty(p.id, active: false);
                  }, success: 'تم الإخفاء');
                  if (done && context.mounted) Navigator.of(context).pop();
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('تعديل الاسم')),
                PopupMenuItem(value: 'phone', child: Text('رقم الهاتف')),
                PopupMenuItem(value: 'hide', child: Text('إخفاء')),
              ],
            ),
          ]),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(Tk.s16),
              children: [
                Panel(
                  color: Tk.brandSoft,
                  child: LabeledMoney(
                    label: isCustomer ? 'المتبقي لنا عند ${p.name}' : 'المتبقي علينا لـ${p.name}',
                    value: current,
                    currency: c.currency,
                    big: true,
                    hint: isCustomer ? 'مبيعات آجلة ناقص ما حصّلناه' : 'بضاعة مستلمة ناقص ما دفعناه',
                  ),
                ),
                const SizedBox(height: Tk.s12),
                _PartyActions(controller: c, party: p),
                const SectionTitle('كشف الحساب'),
                Wrap(spacing: Tk.s8, children: [
                  for (final o in const [(0, 'الكل'), (30, 'آخر 30 يومًا'), (7, 'آخر 7 أيام')])
                    ChoiceChip(label: Text(o.$2), selected: _days == o.$1, onSelected: (_) => setState(() => _days = o.$1)),
                ]),
                const SizedBox(height: Tk.s12),
                if (st.lines.isEmpty)
                  const Panel(child: Text('لا توجد حركات في هذه الفترة.'))
                else
                  Panel(
                    padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: Tk.s4),
                    child: Column(children: [
                      for (final l in st.lines.reversed)
                        InfoRow(
                          title: txTypeLabel(l.type),
                          subtitle: '${dateText(l.at)}${(l.note ?? '').isEmpty ? '' : ' - ${l.note}'}',
                          trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Money(l.amount, currency: c.currency, style: th.titleMedium),
                            Text('الرصيد ${formatMoney(l.balanceAfter)}', style: th.bodySmall),
                          ]),
                        ),
                    ]),
                  ),
                const SizedBox(height: Tk.s12),
                Panel(
                  color: Tk.sunken,
                  child: Text(st.sentence(currency: c.currency), style: th.bodyLarge),
                ),
                const SizedBox(height: Tk.s16),
                FilledButton.icon(
                  onPressed: () => previewAndShare(
                    context,
                    c,
                    title: 'كشف حساب ${p.name}',
                    text: statementText(st, cafeName: c.cafeName, currency: c.currency, typeLabel: txTypeLabel),
                  ),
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

class _PartyActions extends StatelessWidget {
  const _PartyActions({required this.controller, required this.party});
  final AppController controller;
  final Party party;

  @override
  Widget build(BuildContext context) {
    // Quick actions above open the generic form; here we pre-select this person.
    final isCustomer = party.kind == PartyKind.customer;
    final types = isCustomer ? const [TxType.creditSale, TxType.customerCollection] : const [TxType.supplierDelivery, TxType.supplierPayment];
    return Row(children: [
      for (final t in types)
        Padding(
          padding: const EdgeInsetsDirectional.only(end: Tk.s8),
          child: FilledButton.icon(
            onPressed: () => openTxForm(context, controller, type: t, partyId: party.id),
            icon: Icon(txIcon(t)),
            label: Text('${txTypeLabel(t)} لـ ${party.name}', overflow: TextOverflow.ellipsis),
          ),
        ),
    ]);
  }
}
