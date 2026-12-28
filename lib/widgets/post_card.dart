import 'package:flutter/material.dart';
import '../models/post.dart';
import '../theme/app_theme.dart';

class PostCard extends StatefulWidget {
  const PostCard({super.key, required this.post});
  final SpookyPost post;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late bool liked = widget.post.isLiked;
  late int likes = widget.post.reactions;

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final colors = [const Color(0xFF7452A8), const Color(0xFF3D6D70), const Color(0xFF8B5476), const Color(0xFF58649A)];
    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 13),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.line.withValues(alpha: .75)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(radius: 19, backgroundColor: colors[post.avatar % colors.length],
            child: Text(post.username.substring(0, 1).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800))),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(post.username, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            Text('${post.handle} · ${post.time}', style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
          ])),
          if (post.isConfession) _tag('CONFESSION', AppTheme.lavender),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => showModalBottomSheet<void>(context: context, backgroundColor: AppTheme.surfaceRaised,
              builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
                ListTile(leading: const Icon(Icons.bookmark_outline), title: const Text('Save post'), onTap: () => Navigator.pop(context)),
                ListTile(leading: const Icon(Icons.flag_outlined), title: const Text('Report post'), onTap: () => Navigator.pop(context)),
                ListTile(leading: const Icon(Icons.person_off_outlined), title: const Text('Mute account'), onTap: () => Navigator.pop(context)),
              ]))),
            icon: const Icon(Icons.more_horiz, color: AppTheme.muted),
          ),
        ]),
        const SizedBox(height: 14),
        Text(post.text, style: const TextStyle(fontSize: 14, height: 1.55, color: Color(0xFFF0EAF8))),
        const SizedBox(height: 13),
        _tag('# ${post.topic}', AppTheme.muted),
        const SizedBox(height: 13),
        const Divider(height: 1),
        const SizedBox(height: 5),
        Row(children: [
          _action(liked ? Icons.favorite : Icons.favorite_border, '$likes', liked ? const Color(0xFFFF83A8) : AppTheme.muted,
            () => setState(() { liked = !liked; likes += liked ? 1 : -1; })),
          const SizedBox(width: 24),
          _action(Icons.chat_bubble_outline, '${post.replies}', AppTheme.muted, () {}),
          const SizedBox(width: 24),
          _action(Icons.repeat_rounded, 'Share', AppTheme.muted, () {}),
          const Spacer(),
          const Icon(Icons.visibility_outlined, size: 15, color: AppTheme.muted),
          const SizedBox(width: 5),
          const Text('Public', style: TextStyle(color: AppTheme.muted, fontSize: 10)),
        ]),
      ]),
    );
  }

  Widget _tag(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .4)),
  );

  Widget _action(IconData icon, String label, Color color, VoidCallback onTap) => InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(12),
    child: Padding(padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(children: [Icon(icon, size: 17, color: color), const SizedBox(width: 6),
        Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600))])),
  );
}
