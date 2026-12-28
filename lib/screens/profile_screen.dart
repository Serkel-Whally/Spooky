import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/ghost_mark.dart';
import '../widgets/post_card.dart';
import '../data/mock_posts.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.username = 'quietly_here', this.onSignOut});
  final String username;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
    Row(children: [
      const Spacer(),
      IconButton(onPressed: () {}, icon: const Icon(Icons.settings_outlined, color: AppTheme.muted)),
      IconButton(onPressed: onSignOut, tooltip: 'Sign out', icon: const Icon(Icons.logout_rounded, color: AppTheme.muted)),
    ]),
    Center(child: Column(children: [
      Container(width: 88, height: 88, decoration: BoxDecoration(
        shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0xFF8D66D2), Color(0xFF49346D)]),
        boxShadow: [BoxShadow(color: AppTheme.violet.withValues(alpha: .2), blurRadius: 24)]),
        child: const Center(child: GhostMark(size: 52))),
      const SizedBox(height: 13),
      Text('@$username', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
      const SizedBox(height: 3),
      const Text('Your Spooky identity', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
      const SizedBox(height: 10),
      const Text('Here for the conversations, not the spotlight. ✨', textAlign: TextAlign.center,
        style: TextStyle(color: Color(0xFFD4CCDF), fontSize: 12)),
      const SizedBox(height: 17),
      OutlinedButton(onPressed: () {}, style: OutlinedButton.styleFrom(
        side: const BorderSide(color: AppTheme.line), shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(horizontal: 24)),
        child: const Text('Edit profile', style: TextStyle(fontSize: 11))),
    ])),
    const SizedBox(height: 25),
    Container(padding: const EdgeInsets.symmetric(vertical: 17), decoration: BoxDecoration(
      color: AppTheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppTheme.line)),
      child: const Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _Stat(value: '08', label: 'Posts'), _Stat(value: '124', label: 'Followers'), _Stat(value: '86', label: 'Following'),
      ])),
    const SizedBox(height: 22),
    const Text('Your posts', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
    const SizedBox(height: 12),
    PostCard(post: mockPosts.first),
  ]);
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value; final String label;
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
    const SizedBox(height: 3), Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 10)),
  ]);
}
