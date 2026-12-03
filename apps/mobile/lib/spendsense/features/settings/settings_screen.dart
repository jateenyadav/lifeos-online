import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/repos/settings_repo.dart';
import '../../providers.dart';
import '../../services/app_lock.dart';
import '../../services/backup_service.dart';
import '../../widgets/common.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).valueOrNull ?? const <String, String>{};
    final repo = ref.read(settingsRepoProvider);
    final review = ref.watch(reviewCountProvider).valueOrNull ?? 0;
    bool b(String k, bool d) => s[k] == null ? d : s[k] == 'true';
    final bannerSec = int.tryParse(s[SettingKeys.bannerDurationSec] ?? '') ?? 8;

    Future<void> setAndSync(Future<void> f) async {
      await f;
      await ref.read(eventPumpProvider).syncNativeConfig();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _Header('Automatic tracking'),
          ListTile(
            leading: const Icon(Icons.verified_user_outlined),
            title: const Text('Permissions & tracking status'),
            subtitle: const Text('SMS, notification access, floating banner'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/permissions'),
          ),
          ListTile(
            leading: const Icon(Icons.fact_check_outlined),
            title: const Text('Review queue'),
            subtitle: Text(
              review == 0 ? 'Nothing to review' : '$review transaction${review == 1 ? '' : 's'} need attention',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/review'),
          ),
          const _SmsImportTile(),
          ListTile(
            leading: const Icon(Icons.document_scanner_outlined),
            title: const Text('Import UPI Lite screenshot'),
            subtitle: const Text('On-device OCR of payment history screenshots'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/import/screenshot'),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.auto_awesome_outlined),
            title: const Text('Create accounts from bank SMS'),
            subtitle: const Text('New account suffixes in SMS become accounts automatically'),
            value: b(SettingKeys.autoCreateAccounts, true),
            onChanged: (v) => repo.setBool(SettingKeys.autoCreateAccounts, v),
          ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Your name (as banks show it)'),
            subtitle: Text(
              s[SettingKeys.userName]?.isNotEmpty == true
                  ? s[SettingKeys.userName]!
                  : 'Helps detect transfers to yourself',
            ),
            onTap: () async {
              final v = await _text(context, 'Your name', s[SettingKeys.userName]);
              if (v != null) await repo.set(SettingKeys.userName, v);
            },
          ),
          ListTile(
            leading: const Icon(Icons.account_balance_wallet_outlined),
            title: const Text('Default account for app notifications'),
            subtitle: const Text('Used when a UPI app notification does not name an account (e.g. UPI Lite)'),
            trailing: SizedBox(
              width: 140,
              child: Consumer(
                builder: (context, ref, _) {
                  final accounts = ref.watch(accountsProvider).valueOrNull ?? const [];
                  final cur = int.tryParse(s[SettingKeys.notificationDefaultAccount] ?? '') ?? 0;
                  return DropdownButton<int>(
                    isExpanded: true,
                    value: accounts.any((a) => a.id == cur) ? cur : 0,
                    items: [
                      const DropdownMenuItem(value: 0, child: Text('Ask me')),
                      for (final a in accounts)
                        DropdownMenuItem(
                          value: a.id,
                          child: Text(a.nickname, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => repo.setInt(SettingKeys.notificationDefaultAccount, v ?? 0),
                  );
                },
              ),
            ),
          ),
          const _Header('Floating banner'),
          SwitchListTile(
            secondary: const Icon(Icons.picture_in_picture_alt_outlined),
            title: const Text('Show banner for new payments'),
            value: b(SettingKeys.bannerEnabled, true),
            onChanged: (v) => setAndSync(repo.setBool(SettingKeys.bannerEnabled, v)),
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: const Text('Auto-dismiss after'),
            subtitle: Slider(
              value: bannerSec.toDouble().clamp(3, 30),
              min: 3,
              max: 30,
              divisions: 27,
              label: '$bannerSec s',
              onChanged: (v) => repo.setInt(SettingKeys.bannerDurationSec, v.round()),
              onChangeEnd: (_) => ref.read(eventPumpProvider).syncNativeConfig(),
            ),
            trailing: Text('$bannerSec s'),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.do_not_disturb_on_outlined),
            title: const Text('Respect Do Not Disturb'),
            subtitle: const Text('Use a silent notification instead of the banner during DND'),
            value: b(SettingKeys.bannerRespectDnd, true),
            onChanged: (v) => setAndSync(repo.setBool(SettingKeys.bannerRespectDnd, v)),
          ),
          ListTile(
            leading: const Icon(Icons.play_circle_outline),
            title: const Text('Show a test banner'),
            onTap: () => ref.read(nativeBridgeProvider).showTestBanner(),
          ),
          const _Header('Quick Settings tile'),
          ListTile(
            leading: const Icon(Icons.add_box_outlined),
            title: const Text('Add "Quick Add" tile'),
            subtitle: const Text('Or: swipe down twice → tap ✎ edit → drag "SpendSense Quick Add" into your tiles'),
            onTap: () async {
              final ok = await ref.read(nativeBridgeProvider).requestAddTile();
              if (context.mounted && !ok) showSnack(context, 'Add it manually from the Quick Settings edit screen.');
            },
          ),
          const _Header('Organise'),
          ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('Categories'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/categories'),
          ),
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: const Text('Merchants & aliases'),
            subtitle: const Text('Category memory, notes, merge duplicates'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/merchants'),
          ),
          ListTile(
            leading: const Icon(Icons.savings_outlined),
            title: const Text('Budgets'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/budgets'),
          ),
          const _Header('Lock'),
          const _AppLockTiles(),
          const _Header('Appearance & privacy'),
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: const Text('Theme'),
            trailing: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'system', label: Text('Auto')),
                ButtonSegment(value: 'light', label: Text('Light')),
                ButtonSegment(value: 'dark', label: Text('Dark')),
              ],
              selected: {s[SettingKeys.themeMode] ?? 'system'},
              onSelectionChanged: (v) => repo.set(SettingKeys.themeMode, v.first),
            ),
          ),
          SwitchListTile(
            key: const Key('hide_amounts_switch'),
            secondary: const Icon(Icons.visibility_off_outlined),
            title: const Text('Hide amounts'),
            subtitle: const Text('Mask balances and amounts on screen and in the banner'),
            value: b(SettingKeys.hideAmounts, false),
            onChanged: (v) => setAndSync(repo.setBool(SettingKeys.hideAmounts, v)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.emoji_emotions_outlined),
            title: const Text('Show Chillar, your wallet buddy'),
            subtitle: const Text('A friendly helper on the home screen with tips about your spending'),
            value: b(SettingKeys.buddyEnabled, true),
            onChanged: (v) => repo.setBool(SettingKeys.buddyEnabled, v),
          ),
          const ListTile(
            leading: Icon(Icons.lock_outline),
            title: Text('Your data stays on this phone'),
            subtitle: Text(
              'SMS are never uploaded and there are no analytics or ads. Internet is used only for your own encrypted Google Drive backup, if you turn it on.',
            ),
          ),
          const _Header('Backup'),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('Export encrypted backup'),
            subtitle: const Text('Password-protected (AES-256). Save it anywhere you like.'),
            onTap: () => _export(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('Restore from backup'),
            subtitle: const Text('Replaces all data on this phone'),
            onTap: () => _restore(context, ref),
          ),
          Consumer(
            builder: (context, ref, _) {
              final st = ref.watch(driveStatusProvider).valueOrNull;
              return ListTile(
                key: const Key('drive_backup_tile'),
                leading: Icon(st?.connected == true ? Icons.cloud_done_outlined : Icons.add_to_drive),
                title: const Text('Google Drive backup'),
                subtitle: Text(
                  st?.connected == true
                      ? '${st!.email?.isNotEmpty == true ? st.email : 'Connected'} · ${st.frequency.name}'
                      : 'Automatic encrypted backup to your own Drive, like WhatsApp',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/settings/drive'),
              );
            },
          ),
          const SizedBox(height: 24),
          const Center(child: Text('SpendSense 1.4.0 · your data, your phone', style: TextStyle(fontSize: 12))),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final pw = await askPassword(context, confirm: true);
    if (pw == null || !context.mounted) return;
    try {
      final bytes = await BackupService(ref.read(dbProvider)).exportEncrypted(pw);
      final now = DateTime.now();
      final name =
          'spendsense-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.ssbackup';
      final uri = await FilePicker.saveFile(fileName: name, bytes: bytes);
      if (context.mounted) showSnack(context, uri == null ? 'Export cancelled' : 'Encrypted backup saved');
    } catch (e) {
      if (context.mounted) showSnack(context, 'Export failed: $e');
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty || !context.mounted) return;
    final pw = await askPassword(context);
    if (pw == null || !context.mounted) return;
    if (!await confirmDialog(
      context,
      'Replace all data?',
      'Everything on this phone will be replaced by the backup.',
      confirm: 'Restore',
    )) {
      return;
    }
    try {
      final svc = BackupService(ref.read(dbProvider));
      final data = await svc.decrypt(await files.first.xFile.readAsBytes(), pw);
      final n = await svc.restore(data);
      if (context.mounted) showSnack(context, 'Restored $n records');
    } catch (e) {
      if (context.mounted) showSnack(context, 'Restore failed: $e');
    }
  }
}

class _SmsImportTile extends ConsumerStatefulWidget {
  const _SmsImportTile();
  @override
  ConsumerState<_SmsImportTile> createState() => _SmsImportTileState();
}

class _SmsImportTileState extends ConsumerState<_SmsImportTile> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.sms_outlined),
      title: const Text('Import past bank SMS'),
      subtitle: const Text('Reads finance SMS from your inbox; OTPs and offers are skipped'),
      trailing: _busy
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.download),
      onTap: _busy
          ? null
          : () async {
              final bridge = ref.read(nativeBridgeProvider);
              var st = await bridge.permissionStatus();
              if (!st.sms) {
                await bridge.requestSmsPermission();
                st = await bridge.permissionStatus();
                if (!st.sms) {
                  if (context.mounted) showSnack(context, 'SMS permission is needed to import past messages.');
                  return;
                }
              }
              setState(() => _busy = true);
              try {
                final r = await ref.read(eventPumpProvider).importSmsHistory();
                if (context.mounted) {
                  showSnack(
                    context,
                    'Imported ${r.imported}, merged ${r.merged}, skipped ${r.ignored + r.duplicates + r.already}',
                  );
                }
              } catch (e) {
                if (context.mounted) showSnack(context, 'Import failed: $e');
              } finally {
                if (mounted) setState(() => _busy = false);
              }
            },
    );
  }
}

class _Header extends StatelessWidget {
  final String text;
  const _Header(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary),
    ),
  );
}

Future<String?> _text(BuildContext context, String title, String? initial) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(controller: c, autofocus: true, textCapitalization: TextCapitalization.words),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Save')),
      ],
    ),
  );
}

Future<String?> askPassword(
  BuildContext context, {
  bool confirm = false,
  String note = 'Without this password the backup cannot be opened. It is not stored anywhere.',
}) {
  final a = TextEditingController();
  final b = TextEditingController();
  final key = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(confirm ? 'Set backup password' : 'Backup password'),
      content: Form(
        key: key,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: a,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Password'),
              validator: (v) => (v ?? '').length < 6 ? 'At least 6 characters' : null,
            ),
            if (confirm) ...[
              const SizedBox(height: 8),
              TextFormField(
                controller: b,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirm password'),
                validator: (v) => v != a.text ? 'Passwords do not match' : null,
              ),
              const SizedBox(height: 8),
              Text(note, style: const TextStyle(fontSize: 12)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => key.currentState!.validate() ? Navigator.pop(ctx, a.text) : null,
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

/// Fingerprint / face / PIN lock for the whole app.
class _AppLockTiles extends ConsumerWidget {
  const _AppLockTiles();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).valueOrNull ?? const <String, String>{};
    final on = s[SettingKeys.appLock] == 'true';
    final after = int.tryParse(s[SettingKeys.appLockAfterSec] ?? '') ?? AppLockPolicy.defaultAfterSec;
    final repo = ref.read(settingsRepoProvider);
    final auth = ref.read(deviceAuthProvider);
    return Column(
      children: [
        SwitchListTile(
          key: const Key('app_lock_switch'),
          secondary: const Icon(Icons.fingerprint),
          title: const Text('Fingerprint lock'),
          subtitle: const Text('Ask for fingerprint, face or phone PIN when opening SpendSense'),
          value: on,
          onChanged: (v) async {
            if (v && !await auth.available()) {
              if (context.mounted) {
                showSnack(context, 'Set a fingerprint or screen lock in your phone settings first.');
              }
              return;
            }
            if (!await auth.authenticate(v ? 'Turn on SpendSense lock' : 'Turn off SpendSense lock')) return;
            await repo.setBool(SettingKeys.appLock, v);
            if (context.mounted) showSnack(context, v ? 'Lock is on' : 'Lock is off');
          },
        ),
        if (on)
          ListTile(
            key: const Key('app_lock_after'),
            leading: const Icon(Icons.timer_outlined),
            title: const Text('Lock again after'),
            subtitle: Text('${AppLockPolicy.label(after)} in the background'),
            onTap: () async {
              final picked = await showDialog<int>(
                context: context,
                builder: (ctx) => SimpleDialog(
                  title: const Text('Lock again after'),
                  children: [
                    for (final sec in const [0, 30, 60, 300, 900])
                      ListTile(
                        leading: Icon(sec == after ? Icons.radio_button_checked : Icons.radio_button_off),
                        title: Text(AppLockPolicy.label(sec)),
                        onTap: () => Navigator.pop(ctx, sec),
                      ),
                  ],
                ),
              );
              if (picked != null) await repo.setInt(SettingKeys.appLockAfterSec, picked);
            },
          ),
      ],
    );
  }
}
