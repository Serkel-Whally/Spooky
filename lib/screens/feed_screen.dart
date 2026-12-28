import 'package:flutter/material.dart';
import '../models/post.dart';
import '../services/social_service.dart';
import '../theme/app_theme.dart';
import '../widgets/post_card.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});
  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  int selected = 0;
  final tabs = const ['For you', 'Following', 'Trending', 'Latest'];
  final feeds = const ['for-you', 'following', 'trending', 'latest'];
  List<SpookyPost> posts = [];
  bool loading = true;
  String? error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await SocialService.instance.getPosts(feed: feeds[selected]);
      if (!mounted) return;
      setState(() { posts = result; loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { error = SocialService.readableError(e); loading = false; });
    }
  }

  Future<void> _reaction(SpookyPost post, bool active) async {
    try {
      final result = await SocialService.instance.setReaction(post.id, active);
      if (!mounted) return;
      setState(() { posts = posts.map((item) => item.id == post.id ? item.copyWith(isLiked: active, reactions: result['reactionCount'] as int? ?? item.reactions) : item).toList(); });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(SocialService.readableError(e))));
      _load();
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    color: AppTheme.lavender, backgroundColor: AppTheme.surfaceRaised, onRefresh: _load,
    child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
      SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 7, 20, 18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('A little less known. A lot more you.', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
        const SizedBox(height: 17), Container(height: 1, color: AppTheme.line), const SizedBox(height: 13),
        Row(children: List.generate(tabs.length, (i) => Expanded(child: GestureDetector(
          onTap: () { if (selected == i) return; setState(() => selected = i); _load(); },
          child: Container(padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: selected == i ? AppTheme.lavender : Colors.transparent, width: 2))),
            child: Text(tabs[i], textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: selected == i ? FontWeight.w800 : FontWeight.w500, color: selected == i ? Colors.white : AppTheme.muted))))))),
      ]))),
      if (loading) const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator(color: AppTheme.lavender)))
      else if (error != null) SliverFillRemaining(hasScrollBody: false, child: _empty(Icons.cloud_off_outlined, 'Could not load the feed', error!, action: 'Try again', onTap: _load))
      else if (posts.isEmpty) SliverFillRemaining(hasScrollBody: false, child: _empty(Icons.nights_stay_outlined, selected == 1 ? 'Your circle is quiet' : 'It is quiet in here', selected == 1 ? 'Follow people to see their thoughts here.' : 'Be the first to start a conversation.', action: 'Refresh', onTap: _load))
      else SliverPadding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), sliver: SliverList(delegate: SliverChildBuilderDelegate(
        (context, index) { final post = posts[index]; return PostCard(post: post, onLike: (active) => _reaction(post, active)); }, childCount: posts.length))),
    ]),
  );

  Widget _empty(IconData icon, String title, String message, {required String action, required VoidCallback onTap}) => Center(child: Padding(padding: const EdgeInsets.all(30), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 36, color: AppTheme.lavender), const SizedBox(height: 14), Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
    const SizedBox(height: 7), Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.muted, height: 1.5)),
    const SizedBox(height: 14), TextButton(onPressed: onTap, child: Text(action)),
  ])));
}
