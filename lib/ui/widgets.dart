import 'package:flutter/material.dart';

import '../domain/money.dart';
import 'tokens.dart';

enum Tone { neutral, good, bad, warn }

Color toneColor(Tone t) {
  switch (t) {
    case Tone.good:
      return Tk.good;
    case Tone.bad:
      return Tk.bad;
    case Tone.warn:
      return Tk.warn;
    case Tone.neutral:
      return Tk.ink;
  }
}

Color toneSoft(Tone t) {
  switch (t) {
    case Tone.good:
      return Tk.goodSoft;
    case Tone.bad:
      return Tk.badSoft;
    case Tone.warn:
      return Tk.warnSoft;
    case Tone.neutral:
      return Tk.sunken;
  }
}

/// A number always shown left-to-right with English digits, inside Arabic text.
class Num extends StatelessWidget {
  const Num(this.text, {super.key, this.style, this.align = TextAlign.start});
  final String text;
  final TextStyle? style;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(text, style: style, textAlign: align),
    );
  }
}

/// A money value: [value] in piasters, with the currency word after it.
class Money extends StatelessWidget {
  const Money(this.value, {super.key, this.style, this.currency = 'جنيه', this.signed = false});
  final int value;
  final TextStyle? style;
  final String currency;
  final bool signed;

  @override
  Widget build(BuildContext context) {
    final t = (signed && value > 0 ? '+' : '') + formatMoney(value);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text.rich(
        TextSpan(children: [
          TextSpan(text: t),
          TextSpan(text: ' $currency', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        ]),
        style: style ?? Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}

/// White block with a thin border (no shadow, no nested cards).
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(Tk.s16), this.color});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? Tk.card,
        borderRadius: BorderRadius.circular(Tk.radius),
        border: Border.all(color: Tk.line),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return InkWell(borderRadius: BorderRadius.circular(Tk.radius), onTap: onTap, child: box);
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: Tk.s24, bottom: Tk.s8),
      child: Row(
        children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium)),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Status chip: icon + word + soft colour (colour is never the only signal).
class StatusPill extends StatelessWidget {
  const StatusPill(this.text, {super.key, this.icon, this.tone = Tone.neutral});
  final String text;
  final IconData? icon;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Tk.s12, vertical: Tk.s4 + 2),
      decoration: BoxDecoration(color: toneSoft(tone), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16, color: toneColor(tone)), const SizedBox(width: Tk.s4)],
          Flexible(
            child: Text(text, style: TextStyle(color: toneColor(tone), fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

/// A number with its title and a one-line explanation. The only way a headline number is shown.
class LabeledMoney extends StatelessWidget {
  const LabeledMoney({super.key, required this.label, required this.value, this.hint, this.tone = Tone.neutral, this.big = false, this.currency = 'جنيه'});
  final String label;
  final int value;
  final String? hint;
  final Tone tone;
  final bool big;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final th = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: th.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Money(
          value,
          currency: currency,
          style: (big ? th.headlineSmall : th.titleLarge)?.copyWith(color: toneColor(tone)),
        ),
        if (hint != null) Text(hint!, style: th.bodySmall),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.body, this.actionLabel, this.onAction});
  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Tk.s24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44, color: Tk.inkSoft),
          const SizedBox(height: Tk.s12),
          Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: Tk.s4),
          Text(body, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
          if (actionLabel != null) ...[
            const SizedBox(height: Tk.s16),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

/// One row: title and optional subtitle on the start side, a value widget on the end side.
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.title, this.subtitle, this.trailing, this.onTap, this.leading});
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final th = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Tk.minTouch),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Tk.s8),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: Tk.s12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: th.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                    if (subtitle != null) Text(subtitle!, style: th.bodySmall),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: Tk.s12), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

/// The text of a TextField for an amount: English digits, left-to-right, decimal keyboard.
class AmountField extends StatelessWidget {
  const AmountField({super.key, required this.controller, required this.label, this.autofocus = false, this.helper, this.onChanged});
  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final String? helper;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      onChanged: onChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.start,
      style: Theme.of(context).textTheme.titleLarge,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        suffixText: 'جنيه',
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Tk.card,
      ),
    );
  }
}

InputDecoration fieldDecoration(String label, {String? hint, String? helper}) => InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      border: const OutlineInputBorder(),
      filled: true,
      fillColor: Tk.card,
    );

/// A field that looks like an input and opens a list to choose from (works the same in every Flutter version).
class PickerField<T> extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.labelOf,
    required this.onChanged,
    this.allowNone = false,
    this.noneLabel = 'بدون',
    this.emptyHint = 'لا توجد عناصر بعد',
    this.onAdd,
    this.addLabel,
  });
  final String label;
  final T? value;
  final List<T> items;
  final String Function(T) labelOf;
  final ValueChanged<T?> onChanged;
  final bool allowNone;
  final String noneLabel;
  final String emptyHint;
  final Future<T?> Function()? onAdd;
  final String? addLabel;

  @override
  Widget build(BuildContext context) {
    final text = value == null ? (allowNone ? noneLabel : 'اختر') : labelOf(value as T);
    return InkWell(
      onTap: () async {
        final picked = await showModalBottomSheet<_Picked<T>>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (ctx) => SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(Tk.s16, 0, Tk.s16, Tk.s16),
                children: [
                  Text(label, style: Theme.of(ctx).textTheme.titleMedium),
                  const SizedBox(height: Tk.s8),
                  if (allowNone)
                    ListTile(title: Text(noneLabel), onTap: () => Navigator.pop(ctx, _Picked<T>(null))),
                  if (items.isEmpty && onAdd == null) Padding(padding: const EdgeInsets.all(Tk.s16), child: Text(emptyHint)),
                  for (final it in items)
                    ListTile(
                      title: Text(labelOf(it)),
                      trailing: it == value ? const Icon(Icons.check) : null,
                      onTap: () => Navigator.pop(ctx, _Picked<T>(it)),
                    ),
                  if (onAdd != null)
                    ListTile(
                      leading: const Icon(Icons.add),
                      title: Text(addLabel ?? 'إضافة جديد'),
                      onTap: () async {
                        final created = await onAdd!();
                        if (ctx.mounted) Navigator.pop(ctx, created == null ? null : _Picked<T>(created));
                      },
                    ),
                ],
              ),
            ),
          ),
        );
        if (picked != null) onChanged(picked.value);
      },
      child: InputDecorator(
        decoration: fieldDecoration(label).copyWith(suffixIcon: const Icon(Icons.arrow_drop_down)),
        child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
      ),
    );
  }
}

class _Picked<T> {
  const _Picked(this.value);
  final T? value;
}

Future<String?> askText(BuildContext context, {required String title, String? label, String? hint, String confirm = 'حفظ', bool multiline = false}) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        maxLines: multiline ? 3 : 1,
        decoration: fieldDecoration(label ?? '', hint: hint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: Text(confirm)),
      ],
    ),
  );
}

/// Asks for a reason (corrections and re-opening always need one). Returns null when cancelled.
Future<String?> askReason(BuildContext context, {required String title, String confirm = 'تأكيد'}) async {
  final r = await askText(context, title: title, label: 'السبب (مطلوب)', confirm: confirm, multiline: true);
  if (r == null || r.trim().isEmpty) return null;
  return r.trim();
}

Future<bool> askConfirm(BuildContext context, {required String title, required String body, String confirm = 'تأكيد', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: Tk.bad) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return r ?? false;
}

void toast(ScaffoldMessengerState m, String text, {bool error = false}) {
  m
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white),
        const SizedBox(width: Tk.s12),
        Expanded(child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 15))),
      ]),
      backgroundColor: error ? Tk.bad : Tk.good,
      behavior: SnackBarBehavior.floating,
    ));
}

String dateText(DateTime d) {
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${l.year}-${two(l.month)}-${two(l.day)}';
}

String timeText(DateTime d) {
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(l.hour)}:${two(l.minute)}';
}

String dateTimeText(DateTime d) => '${dateText(d)}  ${timeText(d)}';
