import 'package:flutter/material.dart';

import '../domain/labels.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../domain/reports.dart';
import 'controller.dart';
import 'tokens.dart';
import 'tx_flow.dart';
import 'widgets.dart';

/// Every record of one operating day (cancelled and corrected ones stay visible, marked).
class DayBookScreen extends StatelessWidget {
  const DayBookScreen({super.key, required this.controller, required this.dayId});
  final AppController controller;
  final String dayId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final data = controller.data;
        final day = data.days[dayId];
        final txs = Reports.dayBook(data, dayId).reversed.toList();
        return Scaffold(
          appBar: AppBar(title: const Text('دفتر اليومية')),
          body: SafeArea(
            child: day == null
                ? const Center(child: Text('اليوم غير موجود'))
                : txs.isEmpty
                    ? const EmptyState(
                        icon: Icons.menu_book_outlined,
                        title: 'لا توجد عمليات في هذا اليوم',
                        body: 'أي عملية تسجلها ستظهر هنا بالترتيب.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(Tk.s16),
                        itemCount: txs.length + 1,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          if (i == 0) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: Tk.s12),
                              child: Text(
                                'يوم ${dateText(day.openedAt)} - ${day.isOpen ? 'مفتوح' : 'مقفول'}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            );
                          }
                          return TxRow(controller: controller, tx: txs[i - 1]);
                        },
                      ),
          ),
        );
      },
    );
  }
}

String txWho(AppController c, FinTx t) {
  if (t.partyId != null) return c.data.parties[t.partyId]?.name ?? '';
  if (t.employeeId != null) return c.data.employees[t.employeeId]?.name ?? '';
  return t.category ?? '';
}

class TxRow extends StatelessWidget {
  const TxRow({super.key, required this.controller, required this.tx});
  final AppController controller;
  final FinTx tx;

  @override
  Widget build(BuildContext context) {
    final sign = tx.type.cashSign;
    final inactive = !tx.isActive;
    final who = txWho(controller, tx);
    final tone = inactive ? Tone.neutral : (sign > 0 ? Tone.good : (sign < 0 ? Tone.bad : Tone.neutral));
    final style = Theme.of(context).textTheme.titleMedium?.copyWith(
          color: toneColor(tone),
          decoration: inactive ? TextDecoration.lineThrough : null,
        );
    return InfoRow(
      leading: Icon(txIcon(tx.type), color: inactive ? Tk.inkSoft : Tk.brand),
      title: txTypeLabel(tx.type),
      subtitle: [
        if (who.isNotEmpty) who,
        timeText(tx.at),
        if (tx.status == TxStatus.voided) 'ملغاة',
        if (tx.status == TxStatus.superseded) 'معدّلة',
      ].join(' - '),
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Money(tx.amount, style: style, currency: controller.currency),
          Text(
            inactive
                ? 'لا تُحتسب'
                : sign > 0
                    ? 'داخل للدرج'
                    : sign < 0
                        ? 'خارج من الدرج'
                        : 'بدون حركة نقدية',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      onTap: () => showTxDetails(context, controller, tx),
    );
  }
}

Future<void> showTxDetails(BuildContext context, AppController c, FinTx tx) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      final day = c.data.days[tx.dayId];
      final shift = tx.shiftId == null ? null : c.data.shifts[tx.shiftId];
      final editable = tx.isActive && (day?.isOpen ?? false) && (shift == null || shift.isOpen);
      final who = txWho(c, tx);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Tk.s16, 0, Tk.s16, Tk.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(txTypeLabel(tx.type), style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: Tk.s8),
              Money(tx.amount, style: Theme.of(ctx).textTheme.headlineSmall, currency: c.currency),
              const SizedBox(height: Tk.s12),
              if (who.isNotEmpty) Text('الطرف: $who'),
              Text('الوقت: ${dateTimeText(tx.at)}'),
              Text('الشيفت: ${shift?.name ?? 'غير مرتبطة بشيفت'}'),
              if ((tx.category ?? '').isNotEmpty) Text('النوع: ${tx.category}'),
              if ((tx.note ?? '').isNotEmpty) Text('ملاحظة: ${tx.note}'),
              if (tx.status != TxStatus.active) ...[
                const SizedBox(height: Tk.s8),
                StatusPill(
                  tx.status == TxStatus.voided ? 'ملغاة: ${tx.statusReason ?? ''}' : 'تم تعديلها: ${tx.statusReason ?? ''}',
                  icon: Icons.history,
                  tone: Tone.warn,
                ),
              ],
              if (tx.replacesId != null) ...[
                const SizedBox(height: Tk.s8),
                const StatusPill('هذه العملية تصحيح لعملية سابقة', icon: Icons.edit_note),
              ],
              const SizedBox(height: Tk.s16),
              if (editable)
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        openTxForm(context, c, type: tx.type, editing: tx);
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text('تعديل'),
                    ),
                  ),
                  const SizedBox(width: Tk.s12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: Tk.bad),
                      onPressed: () async {
                        final reason = await askReason(ctx, title: 'سبب إلغاء العملية', confirm: 'إلغاء العملية');
                        if (reason == null || !ctx.mounted) return;
                        final ok = await c.run(ctx, () => c.book.voidTx(tx.id, reason: reason), success: 'تم إلغاء العملية (محفوظة في السجل)');
                        if (ok && ctx.mounted) Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.block),
                      label: const Text('إلغاء'),
                    ),
                  ),
                ])
              else if (tx.isActive)
                Text('هذه العملية داخل يوم أو شيفت مقفول. أعد فتحه أولًا إن أردت التعديل.', style: Theme.of(ctx).textTheme.bodySmall),
            ],
          ),
        ),
      );
    },
  );
}
