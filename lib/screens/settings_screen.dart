import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'blocked_accounts_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        const Text('Make Spooky yours', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: -.6)),
        const SizedBox(height: 6),
        const Text('Manage your experience and the people you interact with.', style: TextStyle(color: AppTheme.muted, height: 1.45)),
        const SizedBox(height: 24),
        _section('SAFETY & PRIVACY'),
        _setting(
          context,
          icon: Icons.block_rounded,
          title: 'Blocked accounts',
          subtitle: 'Review accounts you have blocked',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BlockedAccountsScreen())),
        ),
        _setting(
          context,
          icon: Icons.visibility_off_outlined,
          title: 'Your identity',
          subtitle: 'Your public profile uses your Spooky username',
          onTap: () => _info(context, 'Your identity', 'Spooky is pseudonymous to other members. Your email and sign-in details are not displayed on your public profile.'),
        ),
        _setting(
          context,
          icon: Icons.shield_outlined,
          title: 'Community safety',
          subtitle: 'Report harmful content and accounts',
          onTap: () => _info(context, 'Community safety', 'Use the menu on a post to report content or block an account. Reports are sent to the moderation queue for review.'),
        ),
        const SizedBox(height: 22),
        _section('ABOUT'),
        _setting(
          context,
          icon: Icons.nights_stay_outlined,
          title: 'About Spooky',
          subtitle: 'Be yourself. Stay unknown.',
          onTap: () => _info(context, 'About Spooky', 'A little less known. A lot more you. Spooky is a pseudonymous social space built around thoughtful conversations and safer communities.'),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppTheme.line)),
          child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.lock_outline_rounded, color: AppTheme.lavender, size: 20),
            SizedBox(width: 12),
            Expanded(child: Text('Pseudonymous does not mean unaccountable. Spooky uses account-level controls and moderation tools to help protect the community.', style: TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.5))),
          ]),
        ),
      ],
    ),
  );

  static Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 9, left: 3),
    child: Text(title, style: const TextStyle(color: AppTheme.lavender, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
  );

  static Widget _setting(BuildContext context, {required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: AppTheme.line)),
    child: ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      leading: Container(width: 39, height: 39, decoration: BoxDecoration(color: AppTheme.violet.withValues(alpha: .16), borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: AppTheme.lavender, size: 19)),
      title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
      subtitle: Padding(padding: const EdgeInsets.only(top: 3), child: Text(subtitle, style: const TextStyle(color: AppTheme.muted, fontSize: 10))),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
    ),
  );

  static void _info(BuildContext context, String title, String message) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message, style: const TextStyle(color: AppTheme.muted, height: 1.5)),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Got it'))],
    ),
  );
}
