import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/host_app.dart';
import '../../services/drive_backup.dart';
import '../../providers.dart';
import '../../widgets/buddy.dart';
import '../../widgets/common.dart';
import '../../widgets/google_button.dart';
import '../../widgets/glass.dart';
import 'settings_screen.dart' show askPassword;

class DriveBackupScreen extends ConsumerStatefulWidget {
  const DriveBackupScreen({super.key});
  @override
  ConsumerState<DriveBackupScreen> createState() => _DriveBackupScreenState();
}

class _DriveBackupScreenState extends ConsumerState<DriveBackupScreen> {
  String? _busy;
  bool _setupNeeded = false;

  Future<void> _run(String label, Future<void> Function() f) async {
    setState(() => _busy = label);
    try {
      await f();
    } catch (e) {
      if (e is DriveAuthException && e.isSetupMissing) {
        if (mounted) setState(() => _setupNeeded = true);
        return;
      }
      if (mounted) showSnack(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = null);
      ref.invalidate(driveStatusProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(driveStatusProvider).valueOrNull;
    final svc = ref.read(driveBackupProvider);
    final cs = Theme.of(context).colorScheme;
    final connected = st?.connected == true;

    return Scaffold(
      appBar: AppBar(title: const Text('Google Drive backup')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          GlassCard(
            child: Row(
              children: [
                WalletBuddy(mood: connected ? BuddyMood.happy : BuddyMood.thinking, size: 76),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        connected ? 'Your backups are safe with me!' : 'Keep a safe copy in your own Drive',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Encrypted on this phone before upload, kept in a hidden app folder in your Drive. '
                        'No password needed: sign in on a new phone and your data comes back. '
                        '${HostApp.current.otherName} uses the same backups, so both apps show the same money.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_setupNeeded && !connected) ...[const _SetupNeededCard(), const SizedBox(height: 12)],
          if (!connected)
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Step(n: 1, text: 'Sign in with Google'),
                  const _Step(n: 2, text: 'Daily backups turn on by themselves'),
                  const _Step(n: 3, text: 'New phone? Sign in again and everything is restored'),
                  const SizedBox(height: 12),
                  GoogleSignInButton(
                    key: const Key('drive_connect'),
                    onPressed: _busy != null
                        ? null
                        : () => _run('connect', () async {
                            final email = await svc.connect();
                            if ((await svc.status()).frequency == BackupFrequency.off) {
                              await svc.setFrequency(BackupFrequency.daily);
                            }
                            if (context.mounted) showSnack(context, 'Connected ${email ?? ''}');
                          }),
                    busy: _busy == 'connect',
                    label: 'Sign in with Google',
                  ),
                ],
              ),
            )
          else ...[
            GlassCard(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.account_circle_outlined),
                    title: Text(st!.email?.isNotEmpty == true ? st.email! : 'Google account connected'),
                    subtitle: const Text('Backups go to this Google account'),
                    trailing: TextButton(
                      key: const Key('drive_change_account'),
                      onPressed: _busy != null ? null : () => _changeAccount(svc),
                      child: _busy == 'account' ? const _Spinner() : const Text('Change'),
                    ),
                  ),
                  ListTile(
                    key: const Key('drive_password'),
                    leading: Icon(st.hasPassword ? Icons.lock : Icons.lock_open),
                    title: Text(st.hasPassword ? 'Extra password: on' : 'Extra password: off (optional)'),
                    subtitle: Text(
                      st.hasPassword
                          ? 'You will need it to restore on a new phone'
                          : 'Not needed. Your Google sign-in protects the backup. Add one for an extra lock.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      if (st.hasPassword) {
                        if (await confirmDialog(
                          context,
                          'Remove extra password?',
                          'Future backups will restore with just your Google sign-in.',
                          confirm: 'Remove',
                        )) {
                          await _run('password', svc.clearPassword);
                        }
                        return;
                      }
                      final pw = await askPassword(
                        context,
                        confirm: true,
                        note:
                            'Optional. If you set it, you must type it when restoring on a new phone. If you forget it, nobody can open those backups.',
                      );
                      if (pw != null) await _run('password', () => svc.setPassword(pw));
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.schedule),
                    title: const Text('Back up automatically'),
                    subtitle: SegmentedButton<BackupFrequency>(
                      key: const Key('drive_frequency'),
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: BackupFrequency.off, label: Text('Off')),
                        ButtonSegment(value: BackupFrequency.daily, label: Text('Daily')),
                        ButtonSegment(value: BackupFrequency.weekly, label: Text('Weekly')),
                      ],
                      selected: {st.frequency},
                      onSelectionChanged: (v) => _run('freq', () => svc.setFrequency(v.first)),
                    ),
                  ),
                  ListTile(
                    leading: Icon(
                      st.lastError != null ? Icons.error_outline : Icons.history,
                      color: st.lastError != null ? cs.error : null,
                    ),
                    title: Text(
                      st.lastBackupAt == null
                          ? 'No backup yet'
                          : 'Last backup ${Fmt.relativeDay(st.lastBackupAt!)}, ${Fmt.time(st.lastBackupAt!)}',
                    ),
                    subtitle: Text(
                      st.lastError ??
                          (st.lastBackupBytes != null
                              ? '${(st.lastBackupBytes! / 1024).toStringAsFixed(1)} KB encrypted · newest $kDriveKeepBackups kept'
                              : 'Tap "Back up now" to make the first one'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('drive_backup_now'),
              onPressed: _busy != null
                  ? null
                  : () => _run('backup', () async {
                      await svc.backupNow();
                      if (context.mounted) showSnack(context, 'Backed up to Google Drive');
                    }),
              icon: _busy == 'backup' ? const _Spinner() : const Icon(Icons.cloud_upload_outlined),
              label: const Text('Back up now'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy != null ? null : () => _restoreFlow(svc),
              icon: _busy == 'restore' ? const _Spinner() : const Icon(Icons.cloud_download_outlined),
              label: const Text('Restore from Drive'),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _busy != null
                  ? null
                  : () async {
                      if (await confirmDialog(
                        context,
                        'Disconnect Google Drive?',
                        'Automatic backups stop on this phone. Backups already in Drive stay there.',
                        confirm: 'Disconnect',
                      )) {
                        await _run('disconnect', svc.disconnect);
                      }
                    },
              icon: const Icon(Icons.link_off),
              label: const Text('Disconnect'),
            ),
            const SizedBox(height: 12),
            GlassCard(
              padding: const EdgeInsets.fromLTRB(0, 6, 0, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    key: const Key('drive_sync'),
                    secondary: const Icon(Icons.sync),
                    title: Text('Keep in sync with ${HostApp.current.otherName}'),
                    subtitle: Text(
                      st.sync
                          ? 'On: what you add in either app shows up in the other. '
                                'Last checked ${st.lastSyncAt == null ? 'never' : '${Fmt.relativeDay(st.lastSyncAt!)}, ${Fmt.time(st.lastSyncAt!)}'}'
                          : 'Off: this app only makes its own backups',
                    ),
                    value: st.sync,
                    onChanged: _busy != null ? null : (v) => _run('sync', () => svc.setSync(v)),
                  ),
                  if (st.sync)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: OutlinedButton.icon(
                        key: const Key('drive_sync_now'),
                        onPressed: _busy != null ? null : () => _syncNow(svc),
                        icon: _busy == 'syncnow' ? const _Spinner() : const Icon(Icons.sync),
                        label: Text('Sync with ${HostApp.current.otherName} now'),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Pick another Google account for backups (or add a new one).
  Future<void> _changeAccount(DriveBackupService svc) async {
    final go = await confirmDialog(
      context,
      'Change Google account?',
      'Pick another Google account (or add one). New backups go there. '
          'Old backups stay in the current account. ${HostApp.current.otherName} must use the same account to stay in sync.',
      confirm: 'Choose account',
    );
    if (!go || !mounted) return;
    AccountSwitchResult? r;
    await _run('account', () async => r = await svc.changeAccount());
    final res = r;
    if (res == null || !mounted) return;
    if (res.uploaded) {
      showSnack(context, 'Now backing up to ${res.email}. Your data is already there.');
      return;
    }
    final existing = res.existing;
    if (existing == null) return;
    final restore = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('This account already has a backup'),
        content: Text(
          '${res.email} has a backup from ${Fmt.day(existing.createdAt)}, ${Fmt.time(existing.createdAt)} '
          '(made by ${existing.appLabel}).\n\nUse that data here, or keep this phone\'s data and back it up to ${res.email}?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep this phone\'s')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Use that backup')),
        ],
      ),
    );
    if (!mounted || restore == null) return;
    if (restore) {
      await _restoreFile(svc, existing);
    } else {
      await _run('backup', () async {
        await svc.backupNow();
        if (mounted) showSnack(context, 'Backed up to ${res.email}');
      });
    }
  }

  Future<void> _syncNow(DriveBackupService svc) async {
    SyncResult? r;
    await _run('syncnow', () async => r = await svc.syncNow(push: true));
    if (!mounted || r == null) return;
    ref.read(syncStateProvider.notifier).state = r;
    final other = HostApp.current.otherName;
    switch (r!.action) {
      case SyncAction.pulled:
        showSnack(context, 'Got the latest data from ${r!.remote?.appLabel ?? other}');
      case SyncAction.pushed:
        showSnack(context, 'Sent your changes. $other picks them up when it opens.');
      case SyncAction.upToDate:
        showSnack(context, 'Already in sync');
      case SyncAction.conflict:
        showSnack(context, 'Both apps changed. Choose which data to keep on the Home screen.');
      case SyncAction.needsPassword:
        showSnack(context, 'The other backup has an extra password. Use "Restore from Drive".');
      case SyncAction.failed:
        showSnack(context, r!.error ?? 'Sync failed');
      case SyncAction.off:
        break;
    }
  }

  Future<void> _restoreFile(DriveBackupService svc, DriveFile pick) async {
    var needsPassword = false;
    await _run('restore', () async {
      try {
        final n = await svc.restore(pick.id);
        if (mounted) showSnack(context, 'Restored $n records');
      } on BackupPasswordNeeded {
        needsPassword = true;
      }
    });
    if (!needsPassword || !mounted) return;
    final pw = await askPassword(context, note: 'This backup was locked with an extra password.');
    if (pw == null || !mounted) return;
    await _run('restore', () async {
      final n = await svc.restore(pick.id, pw);
      if (mounted) showSnack(context, 'Restored $n records');
    });
  }

  Future<void> _restoreFlow(DriveBackupService svc) async {
    List<DriveFile> files = const [];
    await _run('restore', () async => files = await svc.listBackups());
    if (!mounted) return;
    if (files.isEmpty) {
      showSnack(context, 'No backups found in your Drive yet');
      return;
    }
    final pick = await showModalBottomSheet<DriveFile>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Choose a backup', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            for (final f in files)
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text('${Fmt.day(f.createdAt)}, ${Fmt.time(f.createdAt)}'),
                subtitle: Text('From ${f.appLabel} · ${(f.size / 1024).toStringAsFixed(1)} KB'),
                onTap: () => Navigator.pop(ctx, f),
              ),
          ],
        ),
      ),
    );
    if (pick == null || !mounted) return;
    if (!await confirmDialog(
      context,
      'Replace all data?',
      'Everything on this phone will be replaced by the backup from ${Fmt.day(pick.createdAt)}.',
      confirm: 'Restore',
    )) {
      return;
    }
    await _restoreFile(svc, pick);
  }
}

class _Step extends StatelessWidget {
  final int n;
  final String text;
  const _Step({required this.n, required this.text});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: cs.primary,
            child: Text(
              '$n',
              style: TextStyle(fontSize: 12, color: cs.onPrimary, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();
  @override
  Widget build(BuildContext context) =>
      const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2));
}

/// Shown when Google says this app is not registered (no Android OAuth client).
class _SetupNeededCard extends StatelessWidget {
  const _SetupNeededCard();
  static String get package => HostApp.current.package;
  static String get sha1 => HostApp.current.sha1;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.bodySmall;
    Widget copyRow(String label, String value) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: small),
                SelectableText(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy',
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              showSnack(context, '$label copied');
            },
          ),
        ],
      ),
    );
    return GlassCard(
      key: const Key('drive_setup_needed'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: cs.error),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Google has not approved this app yet', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'One-time setup on a computer (about 10 minutes) at console.cloud.google.com:\n'
            '1. Open the SAME Google Cloud project as ${HostApp.current.otherName} (so both apps share one backup) '
            'and enable "Google Drive API".\n'
            '2. OAuth consent screen: External, add scope drive.appdata, add your Gmail under Test users.\n'
            '3. Credentials → Create OAuth client ID → Android, with these values:',
            style: small,
          ),
          copyRow('Package name', package),
          copyRow('SHA-1 certificate fingerprint', sha1),
          const SizedBox(height: 6),
          Text('Wait 5 minutes after saving, then tap Connect again. No new APK is needed.', style: small),
        ],
      ),
    );
  }
}
