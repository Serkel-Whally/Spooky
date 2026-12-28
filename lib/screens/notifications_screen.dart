import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final items = [
      ('Someone liked your thought', 'Your words reached someone today.', Icons.favorite, const Color(0xFFB96B91), '8m'),
      ('A conversation is growing', '12 new replies in Late night thoughts.', Icons.chat_bubble_outline, AppTheme.lavender, '1h'),
      ('Welcome to Spooky', 'Your quiet corner of the internet starts here.', Icons.waving_hand_outlined, const Color(0xFF79B9A2), '1d'),
    ];
    return ListView(padding: const EdgeInsets.fromLTRB(20, 10, 20, 24), children: [
      const Text('Your activity', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: -.7)),
      const SizedBox(height: 5),
      const Text('The little things happening around you.', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
      const SizedBox(height: 22),
      ...items.map((item) => Container(
        margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: AppTheme.line)),
        child: Row(children: [
          CircleAvatar(backgroundColor: item.$4.withValues(alpha: .18), child: Icon(item.$3, color: item.$4, size: 19)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.$1, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(height: 4), Text(item.$2, style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
          ])),
          Text(item.$5, style: const TextStyle(color: AppTheme.muted, fontSize: 10)),
        ]),
      )),
    ]);
  }
}
