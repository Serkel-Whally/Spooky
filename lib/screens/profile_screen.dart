import 'package:flutter/material.dart';
import '../models/spooky_profile.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ghost_mark.dart';
import '../widgets/post_card.dart';
import '../data/mock_posts.dart';
import 'profile_edit_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.username = 'quietly_here', this.onSignOut});
  final String username;
  final VoidCallback? onSignOut;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<SpookyProfile> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = ProfileService.instance.getProfile();
  }

  Future<void> _edit(SpookyProfile profile) async {
    final updated = await Navigator.of(context).push<SpookyProfile>(
      MaterialPageRoute(builder: (_) => ProfileEditScreen(profile: profile)),
    );
    if (updated != null && mounted) {
      setState(() => _profileFuture = Future.value(updated));
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<SpookyProfile>(
    future: _profileFuture,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator(color: AppTheme.lavender));
      }
      if (snapshot.hasError || !snapshot.hasData) {
        return Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(
          mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded, color: AppTheme.lavender, size: 36),
            const SizedBox(height: 12),
            const Text('Your profile could not load', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
            const SizedBox(height: 7),
            Text(ProfileService.readableError(snapshot.error ?? Exception()),
              textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
            const SizedBox(height: 14),
            FilledButton(onPressed: () => setState(() => _profileFuture = ProfileService.instance.getProfile()),
              child: const Text('Try again')),
          ],
        )));
      }
      final profile = snapshot.data!;
      return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
        Row(children: [
          const Spacer(),
          IconButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())), tooltip: 'Settings', icon: const Icon(Icons.settings_outlined, color: AppTheme.muted)),
          IconButton(onPressed: widget.onSignOut, tooltip: 'Sign out', icon: const Icon(Icons.logout_rounded, color: AppTheme.muted)),
        ]),
        Center(child: Column(children: [
          Container(width: 88, height: 88, decoration: BoxDecoration(
            shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0xFF8D66D2), Color(0xFF49346D)]),
            boxShadow: [BoxShadow(color: AppTheme.violet.withValues(alpha: .2), blurRadius: 24)]),
            child: const Center(child: GhostMark(size: 52))),
          const SizedBox(height: 13),
          if (profile.displayName.isNotEmpty)
            Text(profile.displayName, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          Text('@${profile.username}', style: TextStyle(
            fontSize: profile.displayName.isEmpty ? 19 : 12,
            color: profile.displayName.isEmpty ? Colors.white : AppTheme.muted,
            fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          const Text('Your Spooky identity', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
          if (profile.bio.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(profile.bio, textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFD4CCDF), fontSize: 12)),
          ],
          const SizedBox(height: 17),
          OutlinedButton(onPressed: () => _edit(profile), style: OutlinedButton.styleFrom(
            side: const BorderSide(color: AppTheme.line), shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 24)),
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
    },
  );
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
