import 'package:flutter/material.dart';
import '../models/spooky_profile.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';

class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key, required this.profile});
  final SpookyProfile profile;

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _username = TextEditingController(text: widget.profile.username);
  late final _displayName = TextEditingController(text: widget.profile.displayName);
  late final _bio = TextEditingController(text: widget.profile.bio);
  late String _avatarKey = widget.profile.avatarKey;
  bool _saving = false;

  @override
  void dispose() {
    _username.dispose();
    _displayName.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final updated = await ProfileService.instance.updateProfile(
        username: _username.text.trim(),
        displayName: _displayName.text.trim(),
        bio: _bio.text.trim(),
        avatarKey: _avatarKey,
      );
      if (mounted) Navigator.pop(context, updated);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ProfileService.readableError(error)),
        behavior: SnackBarBehavior.floating,
      ));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit profile'), actions: [
      TextButton(onPressed: _saving ? null : _save, child: _saving
        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
        : const Text('Save')),
    ]),
    body: SafeArea(child: Form(key: _formKey, child: ListView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 30),
      children: [
        Center(child: Column(children: [
          CircleAvatar(radius: 43, backgroundColor: AppTheme.violet.withValues(alpha: .24),
            child: const Icon(Icons.face_3_rounded, size: 48, color: AppTheme.lavender)),
          const SizedBox(height: 10),
          const Text('Choose your ghost', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
        ])),
        const SizedBox(height: 15),
        Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
          for (final avatar in ['ghost_default', 'ghost_lilac', 'ghost_moon', 'ghost_shadow'])
            ChoiceChip(
              label: Text(avatar.replaceAll('ghost_', '').toUpperCase()),
              selected: _avatarKey == avatar,
              onSelected: (_) => setState(() => _avatarKey = avatar),
              selectedColor: AppTheme.violet.withValues(alpha: .3),
            ),
        ]),
        const SizedBox(height: 28),
        _label('USERNAME'),
        TextFormField(controller: _username, textCapitalization: TextCapitalization.none,
          decoration: const InputDecoration(prefixText: '@', hintText: 'your_username'),
          validator: (value) {
            final text = (value ?? '').trim();
            if (!RegExp(r'^[a-zA-Z0-9_]{3,20}$').hasMatch(text)) return 'Use 3–20 letters, numbers or underscores.';
            return null;
          }),
        const SizedBox(height: 20),
        _label('DISPLAY NAME'),
        TextFormField(controller: _displayName, maxLength: 40,
          decoration: const InputDecoration(hintText: 'What should people call you?')),
        const SizedBox(height: 10),
        _label('BIO'),
        TextFormField(controller: _bio, maxLength: 160, maxLines: 4,
          decoration: const InputDecoration(hintText: 'A little about your corner of the world...')),
        const SizedBox(height: 22),
        SizedBox(height: 52, child: FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(backgroundColor: AppTheme.violet),
          child: Text(_saving ? 'Saving...' : 'Save changes'),
        )),
      ],
    ))),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: const TextStyle(color: AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
  );
}