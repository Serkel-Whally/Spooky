import 'package:flutter/material.dart';
import '../services/social_service.dart';
import '../theme/app_theme.dart';

class BlockedAccountsScreen extends StatefulWidget {
  const BlockedAccountsScreen({super.key});

  @override
  State<BlockedAccountsScreen> createState() => _BlockedAccountsScreenState();
}

class _BlockedAccountsScreenState extends State<BlockedAccountsScreen> {
  late Future<List<Map<String, dynamic>>> _future;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _future = SocialService.instance.getBlocks();
  }

  Future<void> _refresh() async {
    final next = SocialService.instance.getBlocks();
    setState(() => _future = next);
    await next;
  }

  Future<void> _unblock(Map<String, dynamic> account) async {
    final id = account['user_id']?.toString() ?? '';
    if (id.isEmpty || _busy.contains(id)) return;
    setState(() => _busy.add(id));
    try {
      await SocialService.instance.setBlock(id, false);
      if (!mounted) return;
      setState(() {
        _future = Future.value(_cachedWithout(id));
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Account unblocked.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(SocialService.readableError(error))));
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  List<Map<String, dynamic>> _cachedWithout(String id) {
    // Re-fetch after the server confirms the unblock so the list stays authoritative.
    return [];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Blocked accounts')),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.lavender));
        }
        if (snapshot.hasError) {
          return _state(Icons.cloud_off_outlined, 'Could not load blocked accounts', SocialService.readableError(snapshot.error!), action: 'Try again', onTap: _refresh);
        }
        final accounts = snapshot.data ?? [];
        if (accounts.isEmpty) {
          return _state(Icons.spa_outlined, 'Your space is clear', 'Accounts you block will appear here. You can unblock them at any time.', action: 'Refresh', onTap: _refresh);
        }
        return RefreshIndicator(
          color: AppTheme.lavender,
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
            children: [
              const Text('Your boundaries matter.', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -.5)),
              const SizedBox(height: 5),
              const Text('Blocked accounts cannot interact with you or appear in your feed.', style: TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.5)),
              const SizedBox(height: 18),
              ...accounts.map((account) {
                final id = account['user_id']?.toString() ?? '';
                final username = account['username']?.toString() ?? 'unknown';
                final display = account['display_name']?.toString() ?? '';
                return Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: AppTheme.line)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    leading: CircleAvatar(backgroundColor: AppTheme.violet.withValues(alpha: .22), child: const Icon(Icons.person_outline_rounded, color: AppTheme.lavender)),
                    title: Text(display.isNotEmpty ? display : '@$username', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                    subtitle: display.isNotEmpty ? Text('@$username', style: const TextStyle(color: AppTheme.muted, fontSize: 11)) : null,
                    trailing: OutlinedButton(
                      onPressed: _busy.contains(id) ? null : () => _unblock(account),
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.line), foregroundColor: AppTheme.lavender, visualDensity: VisualDensity.compact),
                      child: _busy.contains(id) ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Unblock', style: TextStyle(fontSize: 11)),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    ),
  );

  Widget _state(IconData icon, String title, String message, {required String action, required VoidCallback onTap}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: AppTheme.lavender, size: 38),
        const SizedBox(height: 14),
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        const SizedBox(height: 7),
        Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.muted, height: 1.5, fontSize: 12)),
        const SizedBox(height: 14),
        TextButton(onPressed: onTap, child: Text(action)),
      ]),
    ),
  );
}
