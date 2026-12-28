import 'package:flutter/material.dart';
import '../models/post.dart';
import '../services/social_service.dart';
import '../theme/app_theme.dart';

class PostCard extends StatefulWidget {
  const PostCard({super.key, required this.post, this.onLike});
  final SpookyPost post;
  final ValueChanged<bool>? onLike;
  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late bool liked = widget.post.isLiked;
  late bool following = widget.post.isFollowing;
  late int likes = widget.post.reactions;
  late int commentsCount = widget.post.replies;
  bool followBusy = false;
  @override
  void didUpdateWidget(covariant PostCard oldWidget) { super.didUpdateWidget(oldWidget); if (oldWidget.post != widget.post) { liked = widget.post.isLiked; following = widget.post.isFollowing; likes = widget.post.reactions; commentsCount = widget.post.replies; } }

  Future<void> _toggleFollow() async {
    if (followBusy) return;
    final previous = following; setState(() { following = !following; followBusy = true; });
    try { final result = await SocialService.instance.setFollow(widget.post.authorId, following); if (mounted) setState(() => following = result); }
    catch (e) { if (mounted) { setState(() => following = previous); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(SocialService.readableError(e)))); } }
    finally { if (mounted) setState(() => followBusy = false); }
  }

  Future<void> _comments() async {
    final controller = TextEditingController();
    await showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: AppTheme.surfaceRaised, builder: (sheetContext) => Padding(
      padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 18),
      child: SizedBox(height: MediaQuery.of(sheetContext).size.height * .62, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Conversation', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)), const SizedBox(height: 12),
        Expanded(child: FutureBuilder<List<Map<String, dynamic>>>(future: SocialService.instance.getComments(widget.post.id), builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(color: AppTheme.lavender));
          if (snapshot.hasError) return Center(child: Text(SocialService.readableError(snapshot.error!)));
          final rows = snapshot.data ?? [];
          if (rows.isEmpty) return const Center(child: Text('No replies yet. Start the conversation.', style: TextStyle(color: AppTheme.muted)));
          return ListView.separated(itemCount: rows.length, separatorBuilder: (_, __) => const Divider(color: AppTheme.line), itemBuilder: (context, i) {
            final item = rows[i]; final name = item['display_name']?.toString();
            return ListTile(contentPadding: EdgeInsets.zero, leading: const CircleAvatar(backgroundColor: AppTheme.violet, child: Icon(Icons.person_outline)), title: Text(name != null && name.isNotEmpty ? name : '@' + (item['username']?.toString() ?? 'unknown'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)), subtitle: Text(item['body']?.toString() ?? '', style: const TextStyle(color: Colors.white, height: 1.4)));
          });
        })),
        Row(children: [Expanded(child: TextField(controller: controller, maxLength: 500, decoration: const InputDecoration(hintText: 'Write a reply…', counterText: ''))), const SizedBox(width: 8), IconButton.filled(onPressed: () async {
          final text = controller.text.trim(); if (text.isEmpty) return;
          try { await SocialService.instance.addComment(widget.post.id, text); controller.clear(); if (mounted) setState(() => commentsCount++); if (sheetContext.mounted) Navigator.pop(sheetContext); }
          catch (e) { if (sheetContext.mounted) ScaffoldMessenger.of(sheetContext).showSnackBar(SnackBar(content: Text(SocialService.readableError(e)))); }
        }, icon: const Icon(Icons.send_rounded))]),
      ]))),
    ));
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post; const colors = [Color(0xFF7452A8), Color(0xFF3D6D70), Color(0xFF8B5476), Color(0xFF58649A)];
    return Container(margin: const EdgeInsets.only(bottom: 13), padding: const EdgeInsets.fromLTRB(16, 15, 16, 13), decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: AppTheme.line.withValues(alpha: .75))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [CircleAvatar(radius: 19, backgroundColor: colors[post.avatar % colors.length], child: Text(post.username.isEmpty ? '?' : post.username.substring(0, 1).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800))), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(post.username, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)), Text(post.handle + ' · ' + post.time, style: const TextStyle(color: AppTheme.muted, fontSize: 11))])),
        if (!post.isMine && post.authorId.isNotEmpty) TextButton(onPressed: followBusy ? null : _toggleFollow, child: Text(following ? 'Following' : 'Follow', style: const TextStyle(fontSize: 11))),
        if (post.isConfession) _tag('CONFESSION', AppTheme.lavender),
        IconButton(visualDensity: VisualDensity.compact, onPressed: () => showModalBottomSheet<void>(context: context, backgroundColor: AppTheme.surfaceRaised, builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [ListTile(leading: const Icon(Icons.bookmark_outline), title: const Text('Save post'), onTap: () => Navigator.pop(context)), ListTile(leading: const Icon(Icons.flag_outlined), title: const Text('Report post'), onTap: () => Navigator.pop(context)), ListTile(leading: const Icon(Icons.person_off_outlined), title: const Text('Mute account'), onTap: () => Navigator.pop(context))]))), icon: const Icon(Icons.more_horiz, color: AppTheme.muted)),
      ]), const SizedBox(height: 14), Text(post.text, style: const TextStyle(fontSize: 14, height: 1.55, color: Color(0xFFF0EAF8))), const SizedBox(height: 13), _tag('# ' + post.topic, AppTheme.muted), const SizedBox(height: 13), const Divider(height: 1), const SizedBox(height: 5),
      Row(children: [_action(liked ? Icons.favorite : Icons.favorite_border, likes.toString(), liked ? const Color(0xFFFF83A8) : AppTheme.muted, () { final next = !liked; setState(() { liked = next; likes += next ? 1 : -1; }); widget.onLike?.call(next); }), const SizedBox(width: 24), _action(Icons.chat_bubble_outline, commentsCount.toString(), AppTheme.muted, _comments), const SizedBox(width: 24), _action(Icons.repeat_rounded, 'Share', AppTheme.muted, () {}), const Spacer(), const Icon(Icons.visibility_outlined, size: 15, color: AppTheme.muted), const SizedBox(width: 5), const Text('Public', style: TextStyle(color: AppTheme.muted, fontSize: 10))]),
    ]));
  }
  Widget _tag(String text, Color color) => Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)), child: Text(text, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .4)));
  Widget _action(IconData icon, String label, Color color, VoidCallback onTap) => InkWell(onTap: onTap, borderRadius: BorderRadius.circular(12), child: Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(children: [Icon(icon, size: 17, color: color), const SizedBox(width: 6), Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600))])));
}
