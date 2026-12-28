import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ComposeScreen extends StatefulWidget {
  const ComposeScreen({super.key, this.onClose});
  final VoidCallback? onClose;
  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  final controller = TextEditingController();
  String topic = 'Just thinking';
  bool anonymous = true;

  @override
  void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        if (widget.onClose != null) IconButton(onPressed: widget.onClose, icon: const Icon(Icons.close)),
        const Text('Put it out there.', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -.7)),
        const Spacer(),
        TextButton(onPressed: controller.text.trim().isEmpty ? null : () {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Post composer is ready. Publishing will be enabled when your account is connected.')));
          Navigator.maybePop(context);
        }, child: const Text('Post')),
      ]),
      const SizedBox(height: 8),
      const Text('A thought, a question, a moment. This is your space.', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
      const SizedBox(height: 20),
      Expanded(child: TextField(
        controller: controller, maxLines: null, expands: true, textAlignVertical: TextAlignVertical.top,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 17, height: 1.5),
        decoration: const InputDecoration(hintText: 'What is on your mind?', border: InputBorder.none, filled: false),
      )),
      const Divider(),
      const SizedBox(height: 10),
      Wrap(spacing: 8, children: ['Just thinking', 'Life', 'Question', 'Confession'].map((t) => ChoiceChip(
        label: Text(t), selected: topic == t, onSelected: (_) => setState(() => topic = t),
        selectedColor: AppTheme.violet.withValues(alpha: .3),
        backgroundColor: AppTheme.surface,
        side: BorderSide(color: topic == t ? AppTheme.lavender : AppTheme.line),
        labelStyle: TextStyle(fontSize: 11, color: topic == t ? Colors.white : AppTheme.muted),
      )).toList()),
      const SizedBox(height: 15),
      SwitchListTile(
        contentPadding: EdgeInsets.zero, value: anonymous, onChanged: (v) => setState(() => anonymous = v),
        activeColor: AppTheme.lavender,
        title: const Text('Post anonymously', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        subtitle: const Text('Your public identity stays pseudonymous.', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
      ),
      const SizedBox(height: 8),
      Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(14)),
        child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.shield_outlined, size: 17, color: AppTheme.lavender),
          SizedBox(width: 9),
          Expanded(child: Text('Keep it respectful. Your post can be reported if it harms or targets someone.', style: TextStyle(color: AppTheme.muted, fontSize: 10, height: 1.4))),
        ])),
    ]),
  );
}
