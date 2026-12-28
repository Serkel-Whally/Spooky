import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});
  static const topics = [
    ('Late night thoughts', 'A place for the thoughts that visit after dark.', Icons.nightlight_round, Color(0xFF554078)),
    ('Relationships', 'The complicated, beautiful human stuff.', Icons.favorite_border, Color(0xFF75445E)),
    ('Personal growth', 'Small steps, honest progress.', Icons.spa_outlined, Color(0xFF3E655C)),
    ('Confessions', 'Share what you have been holding in.', Icons.masks_outlined, Color(0xFF66518C)),
    ('Creativity', 'Ideas, experiments and unfinished things.', Icons.auto_awesome_outlined, Color(0xFF455D82)),
    ('Life', 'Everything in between.', Icons.public, Color(0xFF78603E)),
  ];

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
    const Text('Find your corner.', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: -.7)),
    const SizedBox(height: 6),
    const Text('Explore conversations happening across Spooky.', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
    const SizedBox(height: 19),
    TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search topics, people, communities')),
    const SizedBox(height: 24),
    const Text('POPULAR COMMUNITIES', style: TextStyle(color: AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
    const SizedBox(height: 12),
    ...topics.map((t) => Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppTheme.line)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
        leading: Container(width: 44, height: 44, decoration: BoxDecoration(color: t.$4.withValues(alpha: .22), borderRadius: BorderRadius.circular(14)),
          child: Icon(t.$3, color: const Color(0xFFD7C2FF))),
        title: Text(t.$1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        subtitle: Text(t.$2, style: const TextStyle(color: AppTheme.muted, fontSize: 10)),
        trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
        onTap: () {},
      ),
    )),
  ]);
}
