import 'package:flutter/material.dart';
import '../services/social_service.dart';
import '../theme/app_theme.dart';

class ComposeScreen extends StatefulWidget {
  const ComposeScreen({super.key, this.onClose, this.onPublished});
  final VoidCallback? onClose;
  final VoidCallback? onPublished;
  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  final controller = TextEditingController();
  String topic = 'Just thinking';
  bool publishing = false;
  static const topics = ['Just thinking', 'Life', 'Question', 'Confession'];

  @override
  void dispose() { controller.dispose(); super.dispose(); }

  Future<void> _publish() async {
    final text = controller.text.trim();
    if (text.isEmpty || publishing) return;
    if (text.length > 1000) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Posts can be up to 1,000 characters.'))); return; }
    setState(() => publishing = true);
    try {
      await SocialService.instance.createPost(body: text, topic: topic, confession: topic == 'Confession');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your post is live.')));
      widget.onPublished?.call();
      if (widget.onClose != null) widget.onClose!(); else Navigator.maybePop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(SocialService.readableError(e))));
    } finally { if (mounted) setState(() => publishing = false); }
  }

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [if (widget.onClose != null) IconButton(onPressed: widget.onClose, icon: const Icon(Icons.close)), const Text('Put it out there.', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -.7)), const Spacer(),
      TextButton(onPressed: controller.text.trim().isEmpty || publishing ? null : _publish, child: publishing ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Post'))]),
    const SizedBox(height: 8), const Text('A thought, a question, a moment. This is your space.', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
    const SizedBox(height: 20), Expanded(child: TextField(controller: controller, maxLength: 1000, maxLines: null, expands: true, textAlignVertical: TextAlignVertical.top, onChanged: (_) => setState(() {}), style: const TextStyle(fontSize: 17, height: 1.5), decoration: const InputDecoration(hintText: 'What is on your mind?', border: InputBorder.none, filled: false, counterStyle: TextStyle(color: AppTheme.muted)))),
    const Divider(), const SizedBox(height: 10), Wrap(spacing: 8, children: topics.map((t) => ChoiceChip(label: Text(t), selected: topic == t, onSelected: (_) => setState(() => topic = t), selectedColor: AppTheme.violet.withValues(alpha: .3), backgroundColor: AppTheme.surface, side: BorderSide(color: topic == t ? AppTheme.lavender : AppTheme.line), labelStyle: TextStyle(fontSize: 11, color: topic == t ? Colors.white : AppTheme.muted))).toList()),
    const SizedBox(height: 15), Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(14)), child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.shield_outlined, size: 17, color: AppTheme.lavender), SizedBox(width: 9), Expanded(child: Text('Your public identity is your Spooky username. Confessions are labelled separately. Keep it respectful.', style: TextStyle(color: AppTheme.muted, fontSize: 10, height: 1.4)))])),
  ]));
}
