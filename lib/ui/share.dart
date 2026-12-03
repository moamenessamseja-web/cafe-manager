import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'controller.dart';
import 'tokens.dart';
import 'widgets.dart';

/// Shows the exact text first (the user previews it), then lets them send it through WhatsApp or copy it.
/// Nothing is ever sent automatically.
Future<void> previewAndShare(BuildContext context, AppController c, {required String title, required String text}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 0, Tk.s16, Tk.s16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: Tk.s4),
                Text('راجع النص قبل الإرسال. لن يُرسل شيء إلا إذا ضغطت إرسال داخل واتساب.', style: Theme.of(ctx).textTheme.bodySmall),
                const SizedBox(height: Tk.s12),
                Flexible(
                  child: Panel(
                    color: Tk.sunken,
                    child: SingleChildScrollView(child: SelectableText(text, style: Theme.of(ctx).textTheme.bodyMedium)),
                  ),
                ),
                const SizedBox(height: Tk.s16),
                Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(ctx);
                        final ok = await c.platform.sendWhatsApp(text);
                        if (!ok) toast(messenger, 'تعذر فتح واتساب. يمكنك نسخ النص ولصقه.', error: true);
                      },
                      icon: const Icon(Icons.send),
                      label: const Text('إرسال عبر واتساب'),
                    ),
                  ),
                  const SizedBox(width: Tk.s12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(ctx);
                      await Clipboard.setData(ClipboardData(text: text));
                      toast(messenger, 'تم نسخ النص');
                    },
                    icon: const Icon(Icons.copy),
                    label: const Text('نسخ'),
                  ),
                ]),
              ],
            ),
          ),
        ),
      );
    },
  );
}
