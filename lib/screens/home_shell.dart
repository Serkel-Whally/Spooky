import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/ghost_mark.dart';
import 'feed_screen.dart';
import 'explore_screen.dart';
import 'compose_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;
  final pages = const [FeedScreen(), ExploreScreen(), SizedBox.shrink(), NotificationsScreen(), ProfileScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Row(children: [GhostMark(size: 29), SizedBox(width: 9),
          Text('spooky', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.8))]),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.search_rounded, color: AppTheme.muted)),
          Padding(padding: const EdgeInsets.only(right: 16), child: IconButton(
            onPressed: () {}, icon: const Icon(Icons.tune_rounded, color: AppTheme.muted))),
        ],
      ),
      body: index == 2 ? const ComposeScreen(onClose: null) : IndexedStack(index: index, children: pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: AppTheme.surface, border: Border(top: BorderSide(color: AppTheme.line))),
        child: SafeArea(top: false, child: SizedBox(height: 64, child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _nav(Icons.home_rounded, 'Home', 0),
            _nav(Icons.explore_outlined, 'Explore', 1),
            GestureDetector(onTap: () => setState(() => index = 2), child: Container(
              width: 48, height: 42, decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF9B70F5), Color(0xFF6840B8)]),
                borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: AppTheme.violet.withValues(alpha: .28), blurRadius: 14)]),
              child: const Icon(Icons.add_rounded, size: 27, color: Colors.white))),
            _nav(Icons.notifications_none_rounded, 'Activity', 3),
            _nav(Icons.person_outline_rounded, 'You', 4),
          ],
        ))),
      ),
    );
  }

  Widget _nav(IconData icon, String label, int value) => GestureDetector(
    onTap: () => setState(() => index = value),
    child: SizedBox(width: 62, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 22, color: index == value ? AppTheme.lavender : AppTheme.muted),
      const SizedBox(height: 3),
      Text(label, style: TextStyle(fontSize: 9, fontWeight: index == value ? FontWeight.w800 : FontWeight.w500,
        color: index == value ? AppTheme.lavender : AppTheme.muted)),
    ])),
  );
}
