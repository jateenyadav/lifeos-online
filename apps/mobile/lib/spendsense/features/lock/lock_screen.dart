import 'package:flutter/material.dart';

import '../../widgets/buddy.dart';

/// Shown over the whole app while it is locked.
class LockScreen extends StatelessWidget {
  final VoidCallback onUnlock;
  final bool busy;
  const LockScreen({super.key, required this.onUnlock, this.busy = false});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      key: const Key('lock_screen'),
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const WalletBuddy(mood: BuddyMood.sleepy, size: 96),
                const SizedBox(height: 16),
                Text('SpendSense is locked', style: t.titleLarge),
                const SizedBox(height: 6),
                Text(
                  'Use your fingerprint, face or phone PIN to open.',
                  textAlign: TextAlign.center,
                  style: t.bodyMedium,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const Key('lock_unlock'),
                  onPressed: busy ? null : onUnlock,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Unlock'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
