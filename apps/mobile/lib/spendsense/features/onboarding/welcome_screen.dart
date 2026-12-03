import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../providers.dart';
import '../../services/drive_backup.dart';
import '../../widgets/buddy.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';
import '../../widgets/google_button.dart';
import '../settings/settings_screen.dart' show askPassword;

const kWelcomeDone = 'welcome_done';

/// First open: one Google sign-in restores the latest backup (no password)
/// and turns on daily backups.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});
  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool _busy = false;
  String? _message;
  bool _setupMissing = false;

  Future<void> _finish() async {
    await ref.read(settingsRepoProvider).set(kWelcomeDone, 'true');
    if (mounted) context.go('/home');
  }

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final svc = ref.read(driveBackupProvider);
    try {
      final r = await svc.signInAndRestore();
      if (!mounted) return;
      if (r.restored != null) {
        showSnack(context, 'Welcome back! Restored your data from ${Fmt.day(r.backup!.createdAt)}');
        await _finish();
        return;
      }
      if (r.needsPassword) {
        final pw = await askPassword(context, note: 'Your backup has an extra password. Enter it to restore.');
        if (pw != null) {
          final n = await svc.restore(r.backup!.id, pw);
          if (mounted) showSnack(context, 'Restored $n records');
        }
        await _finish();
        return;
      }
      showSnack(context, 'Signed in. Daily backups are on.');
      await _finish();
    } on DriveAuthException catch (e) {
      setState(() {
        _message = e.message;
        _setupMissing = e.isSetupMissing;
      });
    } catch (e) {
      setState(() => _message = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
          children: [
            const Center(child: WalletBuddy(mood: BuddyMood.happy, size: 120)),
            const SizedBox(height: 16),
            Text('Welcome to SpendSense', textAlign: TextAlign.center, style: t.headlineSmall),
            const SizedBox(height: 8),
            Text(
              'Sign in with Google once. If you used SpendSense before, your data comes back automatically. No password needed.',
              textAlign: TextAlign.center,
              style: t.bodyMedium,
            ),
            const SizedBox(height: 24),
            const GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Point(Icons.cloud_done_outlined, 'Daily backup to a hidden folder in your own Google Drive'),
                  _Point(Icons.lock_outline, 'Encrypted on your phone. Only your Google account can restore it'),
                  _Point(Icons.phone_android, 'New phone? Sign in again and everything is back'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            GoogleSignInButton(
              key: const Key('welcome_google'),
              onPressed: _busy ? null : _signIn,
              busy: _busy,
              label: 'Continue with Google',
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('welcome_skip'),
              onPressed: _busy ? null : _finish,
              child: const Text('Skip for now'),
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_message!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    if (_setupMissing) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Google sign-in for this app has not been registered yet. Skip for now; you can connect later in Settings → Google Drive backup (it shows the steps).',
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Point(this.icon, this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

/// True when this looks like a brand-new install: never welcomed, no data, not connected.
Future<bool> shouldShowWelcome(WidgetRef ref) async {
  final settings = await ref.read(settingsRepoProvider).getAll();
  if (settings[kWelcomeDone] == 'true') return false;
  if ((await ref.read(driveBackupProvider).status()).connected) return false;
  final db = ref.read(dbProvider);
  final any = await (db.select(db.transactions)..limit(1)).get();
  return any.isEmpty;
}
