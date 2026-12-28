import 'package:flutter/material.dart';
import '../models/auth_user.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ghost_mark.dart';
import 'home_shell.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _username = TextEditingController();
  bool _isSignUp = true;
  bool _obscurePassword = true;
  bool _adultConfirmed = false;
  bool _acceptedTerms = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    if (_isSignUp && (!_adultConfirmed || !_acceptedTerms)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please confirm you meet the age requirement and accept the community terms.'),
      ));
      return;
    }

    setState(() => _busy = true);
    try {
      final AuthUser user;
      if (_isSignUp) {
        user = await AuthService.instance.signUp(
          username: _username.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
        );
      } else {
        user = await AuthService.instance.signIn(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => HomeShell(currentUserName: user.name)),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AuthService.readableError(error)),
        behavior: SnackBarBehavior.floating,
      ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(leading: IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_rounded))),
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(25, 10, 25, 30),
          children: [
            const Center(child: GhostMark(size: 48)),
            const SizedBox(height: 17),
            Text(_isSignUp ? 'Create your space.' : 'Welcome back.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 29, fontWeight: FontWeight.w900, letterSpacing: -.9)),
            const SizedBox(height: 8),
            Text(_isSignUp ? 'A new identity. A world of conversations.' : 'Your corner of Spooky is waiting.',
              textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
            const SizedBox(height: 28),
            if (_isSignUp) ...[
              _fieldLabel('YOUR SPOOKY NAME'),
              TextFormField(
                controller: _username,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.none,
                decoration: const InputDecoration(prefixText: '@', hintText: 'choose_a_username'),
                validator: (value) {
                  final name = (value ?? '').trim();
                  if (name.length < 3 || name.length > 20) return 'Use 3–20 characters.';
                  if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(name)) return 'Use only letters, numbers and underscores.';
                  return null;
                },
              ),
              const SizedBox(height: 17),
            ],
            _fieldLabel('EMAIL ADDRESS'),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(prefixIcon: Icon(Icons.mail_outline_rounded), hintText: 'you@example.com'),
              validator: (value) {
                final email = (value ?? '').trim();
                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) return 'Enter a valid email address.';
                return null;
              },
            ),
            const SizedBox(height: 17),
            _fieldLabel('PASSWORD'),
            TextFormField(
              controller: _password,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: _isSignUp ? const [AutofillHints.newPassword] : const [AutofillHints.password],
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                hintText: _isSignUp ? 'At least 8 characters' : 'Your password',
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                ),
              ),
              validator: (value) {
                if ((value ?? '').length < (_isSignUp ? 8 : 1)) return _isSignUp ? 'Use at least 8 characters.' : 'Enter your password.';
                return null;
              },
            ),
            if (_isSignUp) ...[
              const SizedBox(height: 18),
              _checkRow(
                value: _adultConfirmed,
                onChanged: (value) => setState(() => _adultConfirmed = value ?? false),
                text: 'I confirm that I am 18 years or older.',
              ),
              _checkRow(
                value: _acceptedTerms,
                onChanged: (value) => setState(() => _acceptedTerms = value ?? false),
                text: 'I agree to the Community Guidelines and Privacy Policy.',
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppTheme.line)),
                child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.privacy_tip_outlined, color: AppTheme.lavender, size: 18),
                  SizedBox(width: 10),
                  Expanded(child: Text('Your username is public. Your email and password are not shown to other members. Spooky is pseudonymous, not a promise of absolute anonymity.',
                    style: TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.45))),
                ]),
              ),
            ] else
              Align(alignment: Alignment.centerRight, child: TextButton(
                onPressed: _busy ? null : () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Password recovery will be available in a later account update.'),
                )),
                child: const Text('Forgot password?'),
              )),
            const SizedBox(height: 22),
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: _busy ? null : _submit,
                style: FilledButton.styleFrom(backgroundColor: AppTheme.violet, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17))),
                child: _busy
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(_isSignUp ? 'Create account' : 'Sign in', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(height: 19),
            Row(children: const [
              Expanded(child: Divider()), Padding(padding: EdgeInsets.symmetric(horizontal: 13), child: Text('OR', style: TextStyle(color: AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w800))), Expanded(child: Divider()),
            ]),
            const SizedBox(height: 17),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Google sign-in is not configured in the mobile app yet. Use email and password for now.'),
              )),
              icon: const Icon(Icons.g_mobiledata_rounded, size: 25),
              label: const Text('Continue with Google'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(51), side: const BorderSide(color: AppTheme.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            ),
            const SizedBox(height: 19),
            Center(child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(_isSignUp ? 'Already have an account? ' : 'New to Spooky? ', style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                GestureDetector(
                  onTap: _busy ? null : () => setState(() {
                    _isSignUp = !_isSignUp;
                    _formKey.currentState?.reset();
                  }),
                  child: Text(_isSignUp ? 'Sign in' : 'Create account', style: const TextStyle(color: AppTheme.lavender, fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              ],
            )),
          ],
        ),
      ),
    ),
  );

  Widget _fieldLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: const TextStyle(color: AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
  );

  Widget _checkRow({required bool value, required ValueChanged<bool?> onChanged, required String text}) => CheckboxListTile(
    value: value,
    onChanged: onChanged,
    dense: true,
    contentPadding: EdgeInsets.zero,
    controlAffinity: ListTileControlAffinity.leading,
    title: Text(text, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
    activeColor: AppTheme.violet,
  );
}
