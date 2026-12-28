import 'package:flutter/material.dart';
import '../data/mock_posts.dart';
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

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(slivers: [
      SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 7, 20, 18), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('A little less known. A lot more you.', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
          const SizedBox(height: 17),
          Container(height: 1, color: AppTheme.line),
          const SizedBox(height: 13),
          Row(children: List.generate(tabs.length, (i) => Expanded(child: GestureDetector(
            onTap: () => setState(() => selected = i),
            child: Container(padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(
                color: selected == i ? AppTheme.lavender : Colors.transparent, width: 2))),
              child: Text(tabs[i], textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, fontWeight: selected == i ? FontWeight.w800 : FontWeight.w500,
                  color: selected == i ? Colors.white : AppTheme.muted))))))),
        ],
      ))),
      SliverPadding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        sliver: SliverList(delegate: SliverChildBuilderDelegate(
          (context, index) => PostCard(post: mockPosts[index % mockPosts.length]),
          childCount: mockPosts.length,
        ))),
    ]);
  }
}
