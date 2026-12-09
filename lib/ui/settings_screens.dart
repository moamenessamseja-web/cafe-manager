import 'dart:convert';

import 'package:flutter/material.dart';

import '../domain/models.dart';
import 'controller.dart';
import 'tokens.dart';
import 'widgets.dart';

const List<Color> accentChoices = [
  Color(0xFF7A4326),
  Color(0xFF1F5F4A),
  Color(0xFF1D4E89),
  Color(0xFF6B2D5C),
  Color(0xFF9C2F2F),
  Color(0xFF3D3D3D),
  Color(0xFFF2C14E),
  Color(0xFFE8A87C),
];

/// Cafe name, logo and colour. Stored inside the business data (so a backup brings it back), no new APK needed.
class IdentityScreen extends StatefulWidget {
  const IdentityScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  late final TextEditingController _name = TextEditingController(text: widget.controller.profile?.name ?? '');
  AppController get c => widget.controller;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final p = c.profile!;
        final accent = p.accentColor == null ? Tk.brand : Color(p.accentColor!);
        return Scaffold(
          appBar: AppBar(title: const Text('هوية الكافيه')),
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(Tk.s16), children: [
              Container(
                padding: const EdgeInsets.all(Tk.s16),
                decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(Tk.radius)),
                child: Row(children: [
                  if (p.logoBase64 != null) ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(base64Decode(p.logoBase64!), width: 48, height: 48, fit: BoxFit.cover)),
                  if (p.logoBase64 != null) const SizedBox(width: Tk.s12),
                  Expanded(child: Text(p.name, style: TextStyle(color: Tk.onColor(accent), fontSize: 20, fontWeight: FontWeight.w700))),
                ]),
              ),
              const SizedBox(height: Tk.s4),
              Text('هكذا يظهر رأس التطبيق والتقارير وكشوف الحسابات.', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: Tk.s16),
              TextField(controller: _name, decoration: fieldDecoration('اسم الكافيه')),
              const SizedBox(height: Tk.s8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.tonal(
                  onPressed: () => c.run(context, () async {
                    await c.book.updateProfile(name: _name.text);
                  }, success: 'تم حفظ الاسم'),
                  child: const Text('حفظ الاسم'),
                ),
              ),
              const SectionTitle('اللون'),
              Wrap(spacing: Tk.s12, runSpacing: Tk.s12, children: [
                for (final col in accentChoices)
                  InkWell(
                    onTap: () => c.run(context, () async {
                      await c.book.updateProfile(accentColor: col.toARGB32());
                    }),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(color: col, shape: BoxShape.circle, border: Border.all(color: Tk.line)),
                      child: p.accentColor == col.toARGB32() ? Icon(Icons.check, color: Tk.onColor(col)) : null,
                    ),
                  ),
              ]),
              const SectionTitle('الشعار'),
              Row(children: [
                FilledButton.tonalIcon(
                  onPressed: () => c.run(context, () async {
                    final b64 = await c.platform.pickImageBase64();
                    if (b64 != null) await c.book.updateProfile(logoBase64: b64);
                  }, success: 'تم حفظ الشعار'),
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('اختيار صورة'),
                ),
                const SizedBox(width: Tk.s12),
                if (p.logoBase64 != null)
                  TextButton(
                    onPressed: () => c.run(context, () async {
                      await c.book.updateProfile(clearLogo: true);
                    }),
                    child: const Text('إزالة الشعار'),
                  ),
              ]),
            ]),
          ),
        );
      },
    );
  }
}

String _hhmm(int minutes) {
  final h = (minutes ~/ 60) % 24;
  final m = minutes % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

/// The owner defines how many shifts there are, their names and times. Nothing is assumed.
class ShiftDefsScreen extends StatelessWidget {
  const ShiftDefsScreen({super.key, required this.controller});
  final AppController controller;

  Future<void> _edit(BuildContext context, AppController c, ShiftDef? def) async {
    final defs = List<ShiftDef>.from(c.profile!.shiftDefs);
    final name = TextEditingController(text: def?.name ?? '');
    final sh = TextEditingController(text: def == null ? '' : (def.startMinutes ~/ 60).toString());
    final sm = TextEditingController(text: def == null ? '0' : (def.startMinutes % 60).toString());
    final eh = TextEditingController(text: def == null ? '' : (def.endMinutes ~/ 60).toString());
    final em = TextEditingController(text: def == null ? '0' : (def.endMinutes % 60).toString());
    String? error;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        Widget timeRow(String label, TextEditingController h, TextEditingController m) => Row(children: [
              Expanded(child: Text(label)),
              SizedBox(width: 64, child: TextField(controller: h, keyboardType: TextInputType.number, textDirection: TextDirection.ltr, decoration: fieldDecoration('ساعة'))),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text(':')),
              SizedBox(width: 64, child: TextField(controller: m, keyboardType: TextInputType.number, textDirection: TextDirection.ltr, decoration: fieldDecoration('دقيقة'))),
            ]);
        return AlertDialog(
          title: Text(def == null ? 'شيفت جديد' : 'تعديل الشيفت'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, decoration: fieldDecoration('اسم الشيفت')),
              const SizedBox(height: Tk.s12),
              timeRow('يبدأ (0-23)', sh, sm),
              const SizedBox(height: Tk.s8),
              timeRow('ينتهي (0-23)', eh, em),
              if (error != null) Padding(padding: const EdgeInsets.only(top: Tk.s8), child: Text(error!, style: const TextStyle(color: Tk.bad))),
              const SizedBox(height: Tk.s4),
              const Text('لو الشيفت ينتهي بعد منتصف الليل اكتب وقت نهاية أصغر من وقت البداية.'),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                final a = int.tryParse(sh.text), b = int.tryParse(sm.text), d = int.tryParse(eh.text), e = int.tryParse(em.text);
                if (name.text.trim().isEmpty || a == null || b == null || d == null || e == null || a < 0 || a > 23 || d < 0 || d > 23 || b < 0 || b > 59 || e < 0 || e > 59) {
                  setS(() => error = 'اكتب اسمًا وأوقاتًا صحيحة');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('حفظ'),
            ),
          ],
        );
      }),
    );
    if (saved != true || !context.mounted) return;
    final entry = ShiftDef(
      id: def?.id ?? c.book.ids.next('def'),
      name: name.text.trim(),
      startMinutes: int.parse(sh.text) * 60 + int.parse(sm.text),
      endMinutes: int.parse(eh.text) * 60 + int.parse(em.text),
    );
    if (def == null) {
      defs.add(entry);
    } else {
      defs[defs.indexWhere((d) => d.id == def.id)] = entry;
    }
    await c.run(context, () async {
      await c.book.updateProfile(shiftDefs: defs);
    }, success: 'تم حفظ الشيفتات');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final defs = c.profile!.shiftDefs;
        return Scaffold(
          appBar: AppBar(title: const Text('الشيفتات')),
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(Tk.s16), children: [
              Text('عرّف شيفتات الكافيه بنفسك: عددها وأسماءها ومواعيدها. لو مفيش شيفتات تقدر تشتغل بدونها.', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: Tk.s12),
              FilledButton.icon(onPressed: () => _edit(context, c, null), icon: const Icon(Icons.add), label: const Text('إضافة شيفت')),
              const SizedBox(height: Tk.s12),
              if (defs.isEmpty)
                const EmptyState(icon: Icons.schedule, title: 'لا توجد شيفتات معرّفة', body: 'أضف شيفتًا مثل: الصباحي من 6:00 إلى 14:00.')
              else
                Panel(
                  padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: Tk.s4),
                  child: Column(children: [
                    for (final d in defs)
                      InfoRow(
                        title: d.name,
                        subtitle: 'من ${_hhmm(d.startMinutes)} إلى ${_hhmm(d.endMinutes)}',
                        trailing: IconButton(
                          tooltip: 'حذف',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            final ok = await askConfirm(context, title: 'حذف تعريف الشيفت؟', body: 'الشيفتات التي تم تسجيلها قبل ذلك تبقى كما هي.', confirm: 'حذف', danger: true);
                            if (!ok || !context.mounted) return;
                            await c.run(context, () async {
                              await c.book.updateProfile(shiftDefs: defs.where((x) => x.id != d.id).toList());
                            }, success: 'تم الحذف');
                          },
                        ),
                        onTap: () => _edit(context, c, d),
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
