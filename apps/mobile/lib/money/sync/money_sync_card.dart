import 'package:flutter/material.dart';

import '../../auth/auth_api.dart' show ApiException;
import '../../theme/tokens.dart';
import '../../widgets/ui.dart';
import 'money_sync.dart';
import 'money_sync_controller.dart';

/// More → Money sync: on/off, photos, status, stop and delete.
class MoneySyncCard extends StatelessWidget {
  const MoneySyncCard({super.key, required this.controller});
  final MoneySyncController controller;

  static const privacyNote =
      'Your Money data (payments, accounts, khata, budgets) will also be '
      'stored on your LifeOS server so the website can show it. Message '
      'texts are never sent.';

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final s = controller.sync;
      final c = context.lc;
      final t = Theme.of(context).textTheme;
      final bad =
          s.status == MoneySyncStatus.error ||
          s.status == MoneySyncStatus.signedOut;
      return LCard(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              key: const Key('money_sync_toggle'),
              secondary: IconTile(
                Icons.sync_rounded,
                color: LifeColors.money,
                size: 36,
              ),
              value: s.enabled,
              onChanged: controller.setEnabled,
              title: const Text('Sync Money with LifeOS'),
              subtitle: const Text(privacyNote),
            ),
            if (s.enabled)
              SwitchListTile(
                key: const Key('money_sync_photos'),
                secondary: IconTile(
                  Icons.photo_outlined,
                  color: LifeColors.notes,
                  size: 36,
                ),
                value: s.photosOn,
                onChanged: controller.setPhotos,
                title: const Text('Photos'),
                subtitle: const Text(
                  'Receipt and khata photos, made smaller before sending',
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                statusLine(s, DateTime.now()),
                key: const Key('money_sync_status'),
                style: t.bodySmall?.copyWith(color: bad ? c.danger : null),
              ),
            ),
            if (s.enabled || s.linked)
              ListTile(
                key: const Key('money_sync_stop'),
                leading: Icon(Icons.cloud_off_outlined, color: c.danger),
                title: Text(
                  'Stop syncing and delete from server',
                  style: TextStyle(color: c.danger),
                ),
                subtitle: const Text('Your Money data stays on this phone.'),
                onTap: () => _stop(context),
              ),
          ],
        ),
      );
    },
  );

  Future<void> _stop(BuildContext context) async {
    final ok = await confirm(
      context,
      title: 'Stop Money sync?',
      body:
          'The LifeOS server deletes its copy of your Money data and photos. '
          'The website will not show them any more. Everything stays on this '
          'phone and in your Google Drive backup.',
      yes: 'Stop and delete',
    );
    if (!ok || !context.mounted) return;
    try {
      await controller.stopAndDelete();
      if (context.mounted) snack(context, 'Money sync stopped.');
    } on ApiException catch (e) {
      if (context.mounted) snack(context, e.message);
    }
  }

  /// "Synced 2 min ago · 1 not synced", errors, or off.
  static String statusLine(MoneySync s, DateTime now) {
    if (!s.enabled) {
      return s.message ??
          'Off. Your Money data stays on this phone and in your Google '
              'Drive backup.';
    }
    final extra = [
      if (s.parkedCount > 0) '${s.parkedCount} not synced (refused)',
      if (s.inboxCount > 0) '${s.inboxCount} waiting',
      ?s.photoMessage,
    ];
    final tail = extra.isEmpty ? '' : ' · ${extra.join(' · ')}';
    switch (s.status) {
      case MoneySyncStatus.syncing:
        return 'Syncing…$tail';
      case MoneySyncStatus.offline:
        return 'Offline. Changes are kept and sent later.$tail';
      case MoneySyncStatus.signedOut:
        return 'Sign in again to sync your money.';
      case MoneySyncStatus.error:
        return '${s.message ?? 'Sync failed. It will try again.'}$tail';
      case MoneySyncStatus.idle:
      case MoneySyncStatus.synced:
        final at = s.lastSyncAt;
        if (at == null) return 'Not synced yet.$tail';
        return 'Synced ${ago(at, now)}$tail';
    }
  }

  static String ago(DateTime at, DateTime now) {
    final d = now.difference(at);
    if (d.inSeconds < 60) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    final days = d.inDays;
    return days == 1 ? 'yesterday' : '$days days ago';
  }
}
