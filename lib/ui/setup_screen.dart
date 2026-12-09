import 'package:flutter/material.dart';

import 'controller.dart';
import 'tokens.dart';
import 'widgets.dart';

/// First run: only the café name is needed. Everything else can be set later.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _name = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    final c = widget.controller;
    setState(() => _busy = true);
    final ok = await c.run(context, () async {
      await c.book.createProfile(name: _name.text);
      try {
        await c.reminder.backend.requestPermission();
      } catch (_) {}
      await c.syncReminder();
    });
    if (mounted && !ok) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final th = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Tk.s24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.local_cafe_outlined, size: 56, color: Tk.brand),
              const SizedBox(height: Tk.s16),
              Text('مدير الكافيه', style: th.headlineSmall),
              const SizedBox(height: Tk.s8),
              Text('تعرف من موبايلك: قفلت كام، مين جه ومين غاب، ومين ليه فلوس ومين عليه فلوس.', style: th.bodyLarge),
              const SizedBox(height: Tk.s24),
              TextField(controller: _name, decoration: fieldDecoration('اسم الكافيه'), textInputAction: TextInputAction.done, onSubmitted: (_) => _go()),
              const SizedBox(height: Tk.s16),
              SizedBox(width: double.infinity, height: 56, child: FilledButton(onPressed: _busy ? null : _go, child: const Text('ابدأ'))),
              const SizedBox(height: Tk.s12),
              Text('بياناتك تُحفظ على هذا الهاتف فقط. من الإعدادات تقدر تضيف الشعار والشيفتات، ومن النسخ الاحتياطي تحفظ بياناتك.', style: th.bodySmall),
            ]),
          ),
        ),
      ),
    );
  }
}
