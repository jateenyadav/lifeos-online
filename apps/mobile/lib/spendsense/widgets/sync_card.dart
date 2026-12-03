import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/host_app.dart';
import '../features/settings/settings_screen.dart' show askPassword;
import '../providers.dart';
import '../services/drive_backup.dart';
import 'common.dart';
import 'glass.dart';

/// Shown on Home when the other app (or phone) saved newer data but this
/// phone also has changes of its own: the user picks which to keep.
class SyncConflictCard extends ConsumerStatefulWidget {
  const SyncConflictCard({super.key});
  @override
  ConsumerState<SyncConflictCard> createState() => _SyncConflictCardState();
}

class _SyncConflictCardState extends ConsumerState<SyncConflictCard> {
  bool _busy = false;

  Future<void> _go(Future<void> Function(DriveBackupService svc) f) async {
    setState(() => _busy = true);
    try {
      await f(ref.read(driveBackupProvider));
      ref.read(syncStateProvider.notifier).state = const SyncResult(SyncAction.upToDate);
    } on BackupPasswordNeeded {
      if (!mounted) return;
      final r = ref.read(syncStateProvider)?.remote;
      final pw = await askPassword(context, note: 'That backup has an extra password.');
      if (pw != null && r != null) {
        await ref.read(driveBackupProvider).takeRemote(r, pw);
        ref.read(syncStateProvider.notifier).state = const SyncResult(SyncAction.upToDate);
      }
    } catch (e) {
      if (mounted) showSnack(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(syncStateProvider);
    final remote = s?.remote;
    if (s == null || remote == null || (s.action != SyncAction.conflict && s.action != SyncAction.needsPassword)) {
      return const SizedBox.shrink();
    }
    final cs = Theme.of(context).colorScheme;
    final when = '${Fmt.relativeDay(remote.createdAt)}, ${Fmt.time(remote.createdAt)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        key: const Key('sync_conflict_card'),
        tint: cs.tertiaryContainer,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.sync_problem, color: cs.tertiary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${remote.appLabel} saved newer data',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              s.action == SyncAction.needsPassword
                  ? 'The backup from $when has an extra password.'
                  : 'Saved $when, but this app also has new changes. Which one should both apps keep?',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('sync_keep_mine'),
                    onPressed: _busy ? null : () => _go((svc) => svc.keepLocal()),
                    child: Text('Keep ${HostApp.current.name}\'s'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    key: const Key('sync_use_remote'),
                    onPressed: _busy ? null : () => _go((svc) => svc.takeRemote(remote)),
                    child: Text('Use ${remote.appLabel}\'s'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
