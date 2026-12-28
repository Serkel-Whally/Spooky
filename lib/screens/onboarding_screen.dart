import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/ghost_mark.dart';
import 'auth_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  static const _slides = [
    _SlideData(
      title: 'A space that\nfeels like yours.',
      body: 'Find your people, share what is on your mind, and make room for conversations that matter.',
      icon: Icons.forum_rounded,
      eyebrow: 'WELCOME TO SPOOKY',
    ),
    _SlideData(
      title: 'Be yourself.\nStay unknown.',
      body: 'Choose a name that feels right. Other members see your Spooky identity, not your real-world identity.',
      icon: Icons.visibility_off_rounded,
      eyebrow: 'YOUR IDENTITY, YOUR WAY',
    ),
    _SlideData(
      title: 'Your safety\ncomes with you.',
      body: 'You stay in control with privacy settings, blocking, reporting, and community standards.',
      icon: Icons.shield_moon_rounded,
      eyebrow: 'A MORE THOUGHTFUL COMMUNITY',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < _slides.length - 1) {
      _controller.nextPage(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    } else {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AuthScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_page];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(25, 20, 25, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: const [
                GhostMark(size: 31),
                SizedBox(width: 10),
                Text('spooky', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.8)),
              ]),
              const Spacer(),
              SizedBox(
                height: 300,
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (value) => setState(() => _page = value),
                  itemBuilder: (context, index) => _Illustration(slide: _slides[index]),
                ),
              ),
              const SizedBox(height: 28),
              Text(slide.eyebrow, style: const TextStyle(color: AppTheme.lavender, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.6)),
              const SizedBox(height: 13),
              Text(slide.title, style: const TextStyle(fontSize: 37, height: 1.05, fontWeight: FontWeight.w900, letterSpacing: -1.3)),
              const SizedBox(height: 14),
              Text(slide.body, style: const TextStyle(color: AppTheme.muted, fontSize: 14, height: 1.6)),
              const Spacer(),
              Row(children: List.generate(_slides.length, (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.only(right: 6),
                height: 5,
                width: i == _page ? 25 : 7,
                decoration: BoxDecoration(color: i == _page ? AppTheme.lavender : AppTheme.line, borderRadius: BorderRadius.circular(8)),
              ))),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _next,
                  style: FilledButton.styleFrom(backgroundColor: AppTheme.violet, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17))),
                  child: Text(_page == _slides.length - 1 ? 'Create your identity' : 'Continue', style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 13),
              Center(child: TextButton(
                onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AuthScreen())),
                child: const Text('I already have an account', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
              )),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideData {
  const _SlideData({required this.title, required this.body, required this.icon, required this.eyebrow});
  final String title;
  final String body;
  final IconData icon;
  final String eyebrow;
}

class _Illustration extends StatelessWidget {
  const _Illustration({required this.slide});
  final _SlideData slide;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 250,
      height: 250,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [AppTheme.violet.withValues(alpha: .28), AppTheme.background]),
        border: Border.all(color: AppTheme.line.withValues(alpha: .8)),
      ),
      child: Stack(alignment: Alignment.center, children: [
        Container(width: 170, height: 170, decoration: BoxDecoration(
          shape: BoxShape.circle, border: Border.all(color: AppTheme.lavender.withValues(alpha: .16), width: 1.2))),
        Container(width: 118, height: 118, decoration: BoxDecoration(
          shape: BoxShape.circle, color: AppTheme.surfaceRaised,
          boxShadow: [BoxShadow(color: AppTheme.violet.withValues(alpha: .25), blurRadius: 35)]),
          child: Center(child: Icon(slide.icon, size: 52, color: AppTheme.lavender))),
        const Positioned(top: 24, right: 34, child: Icon(Icons.auto_awesome, size: 20, color: AppTheme.lavender)),
        const Positioned(bottom: 37, left: 28, child: Icon(Icons.circle, size: 8, color: AppTheme.lavender)),
      ]),
    ),
  );
}
