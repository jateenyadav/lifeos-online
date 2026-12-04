import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../spendsense/providers.dart' show nativeBridgeProvider;
import '../../widgets/motion.dart';
import '../../theme/tokens.dart';
import '../../widgets/ui.dart';
import '../data/models.dart';
import '../formulas.dart' as f;
import '../gym_controller.dart';
import '../health/gym_health.dart' show stepSourceName;
import '../logic.dart';
import '../sync/gym_sync.dart';
import 'connect_watch_screen.dart';
import 'widgets.dart';

/// Gym settings: profile (§3.1, each with "why we ask"), goals, reminder,
/// Health Connect, sync and Drive backup.
class GymSettingsScreen extends StatefulWidget {
  const GymSettingsScreen({super.key, required this.gym});
  final GymController gym;
  @override
  State<GymSettingsScreen> createState() => _GymSettingsScreenState();
}

class _GymSettingsScreenState extends State<GymSettingsScreen> {
  GymController get gym => widget.gym;
  bool _backupBusy = false;
  DateTime? _lastBackup;
  String? _backupError;
  String? _driveEmail;
  bool? _driveConnected;

  @override
  void initState() {
    super.initState();
    _loadBackup();
  }

  Future<void> _loadBackup() async {
    final b = gym.backup;
    if (b == null) return;
    try {
      final st = await b.status();
      final last = await b.lastBackupAt();
      final err = await b.lastError();
      if (!mounted) return;
      setState(() {
        _driveConnected = st.connected;
        _driveEmail = st.email;
        _lastBackup = last;
        _backupError = err;
      });
    } catch (_) {}
  }

  Future<void> _backupAction(Future<String> Function() run) async {
    if (_backupBusy) return;
    setState(() => _backupBusy = true);
    try {
      final msg = await run();
      if (mounted) snack(context, msg);
    } catch (e) {
      if (mounted) snack(context, '$e');
    } finally {
      if (mounted) setState(() => _backupBusy = false);
      await _loadBackup();
    }
  }

  void _save(Profile p) => gym.saveProfile(p);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: gym,
    builder: (context, _) {
      final t = Theme.of(context).textTheme;
      final p = gym.profile;
      final tg = gym.targets;
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Gym settings')),
        body: AuroraBackground(
          intensity: .5,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
            children: [
              LCard(
                hero: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your daily numbers', style: t.titleMedium),
                    const SizedBox(height: 8),
                    Text(
                      tg.kcal == null
                          ? 'Add your height, weight and birth year to see a daily food target.'
                          : 'Eat about ${fmtInt(tg.kcal!)} kcal and ${fmtInt(tg.proteinG!)} g protein '
                                '(${fmtInt(f.proteinRange(p.weightKg!).$1)} to ${fmtInt(f.proteinRange(p.weightKg!).$2)} g is fine). '
                                'Your body uses about ${fmtInt(tg.bmr!)} kcal at rest.',
                      key: const Key('settings_targets'),
                      style: t.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SectionHeader('About you'),
              Text(
                'Why we ask: these give a fair food target and better calorie numbers. All are optional and stay in your account.',
                style: t.bodySmall,
              ),
              const SizedBox(height: 10),
              _Label('Sex', 'Changes the resting-energy formula a little.'),
              SegmentedButton<String>(
                key: const Key('settings_sex'),
                segments: const [
                  ButtonSegment(value: 'male', label: Text('Male')),
                  ButtonSegment(value: 'female', label: Text('Female')),
                  ButtonSegment(value: '', label: Text('Not set')),
                ],
                selected: {p.sex ?? ''},
                onSelectionChanged: (v) =>
                    _save(p.copyWith(sex: v.first.isEmpty ? null : v.first)),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _NumField(
                      key: const Key('settings_birth'),
                      label: 'Birth year',
                      value: p.birthYear?.toDouble(),
                      onChanged: (v) {
                        final y = v?.round();
                        if (y == null ||
                            (y >= 1920 && y <= DateTime.now().year - 10)) {
                          _save(p.copyWith(birthYear: y));
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _NumField(
                      key: const Key('settings_height'),
                      label: 'Height (cm)',
                      value: p.heightCm,
                      onChanged: (v) {
                        if (v == null || (v >= 100 && v <= 250)) {
                          _save(p.copyWith(heightCm: v));
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _NumField(
                key: ValueKey('settings_weight_${p.units}'),
                label: 'Weight (${p.units})',
                helper:
                    'Optional. Used for calories and protein. No daily weigh-ins.',
                value: p.weightKg == null
                    ? null
                    : double.tryParse(showWeight(p.weightKg, p, unit: false)),
                onChanged: (v) {
                  final kg = v == null ? null : toKg(v, p);
                  if (kg == null || (kg >= 25 && kg <= 300)) {
                    _save(p.copyWith(weightKg: kg));
                  }
                },
              ),
              const SizedBox(height: 14),
              _Label(
                'How active are you outside the gym?',
                'Sets your daily energy estimate.',
              ),
              _Choice(
                value: p.activity,
                options: const {
                  'low': 'Mostly sitting',
                  'light': 'Light',
                  'moderate': 'Moderate',
                  'high': 'Very active',
                },
                onChanged: (v) => _save(p.copyWith(activity: v)),
              ),
              const SizedBox(height: 14),
              _Label(
                'Goal',
                'Gentle steps only. The target never goes below a safe floor.',
              ),
              _Choice(
                keyPrefix: 'goal',
                value: p.goal,
                options: goalLabels,
                onChanged: (v) => _save(p.copyWith(goal: v)),
              ),
              const SectionHeader('Habits'),
              _Row(
                'Step goal',
                GymStepper(
                  keyPrefix: 'settings_steps',
                  label: 'steps',
                  value: p.stepGoal.toDouble(),
                  step: 500,
                  min: 1000,
                  max: 50000,
                  onChanged: (v) => _save(p.copyWith(stepGoal: v.round())),
                ),
              ),
              _Row(
                'Gym days a week',
                GymStepper(
                  keyPrefix: 'settings_days',
                  label: 'days',
                  value: p.gymDaysPerWeek.toDouble(),
                  min: 1,
                  max: 7,
                  onChanged: (v) =>
                      _save(p.copyWith(gymDaysPerWeek: v.round())),
                ),
              ),
              _Row(
                'Rest between sets',
                GymStepper(
                  label: 'rest',
                  suffix: 'sec',
                  value: p.restSeconds.toDouble(),
                  step: 15,
                  min: 15,
                  max: 600,
                  onChanged: (v) => _save(p.copyWith(restSeconds: v.round())),
                ),
              ),
              const SizedBox(height: 6),
              _Label('Units', null),
              SegmentedButton<String>(
                key: const Key('settings_units'),
                segments: const [
                  ButtonSegment(value: 'kg', label: Text('kg')),
                  ButtonSegment(value: 'lb', label: Text('lb')),
                ],
                selected: {p.units},
                onSelectionChanged: (v) => _save(p.copyWith(units: v.first)),
              ),
              const SizedBox(height: 14),
              _Label(
                'Nudge tone',
                nudgeLine(p.nudge, gym.clock(), doneToday: false),
              ),
              _Choice(
                value: p.nudge,
                options: const {
                  'firm': 'Firm',
                  'gentle': 'Gentle',
                  'fun': 'Fun',
                },
                onChanged: (v) => _save(p.copyWith(nudge: v)),
              ),
              const SectionHeader('Evening reminder'),
              SwitchListTile(
                key: const Key('settings_reminder'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Remind me if I have not trained'),
                subtitle: Text(
                  'At ${gym.reminderTime}, only on days without a session or tick.',
                ),
                value: gym.reminderOn,
                onChanged: (v) async {
                  if (v) {
                    try {
                      await ProviderScope.containerOf(
                        context,
                        listen: false,
                      ).read(nativeBridgeProvider).requestPostNotifications();
                    } catch (_) {}
                  }
                  await gym.setReminder(on: v);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Time'),
                trailing: Text(gym.reminderTime, style: t.titleMedium),
                onTap: () async {
                  final parts = gym.reminderTime.split(':');
                  final r = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                      hour: int.tryParse(parts[0]) ?? 19,
                      minute: int.tryParse(parts[1]) ?? 0,
                    ),
                  );
                  if (r != null) {
                    await gym.setReminder(
                      time:
                          '${r.hour.toString().padLeft(2, '0')}:${r.minute.toString().padLeft(2, '0')}',
                    );
                  }
                },
              ),
              const SectionHeader('Watch and steps'),
              LCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ConnectWatchScreen(gym: gym),
                  ),
                ),
                child: Row(
                  children: [
                    const IconTile(Icons.watch_rounded, color: LifeColors.gym),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        gym.hcGranted
                            ? 'Health Connect connected'
                            : gym.phoneStepsAllowed
                            ? 'Phone step counter on'
                            : 'Connect your watch',
                        key: const Key('settings_health'),
                        style: t.titleSmall,
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
              if (gym.hcGranted && gym.stepSources.isNotEmpty) ...[
                const SizedBox(height: 10),
                _stepSourceCard(t),
              ],
              const SectionHeader('Sync'),
              _syncCard(t),
              const SectionHeader('Google Drive backup'),
              _backupCard(t),
            ],
          ),
        ),
      );
    },
  );

  /// Which app's steps to show. Automatic = the watch app (Nothing X), so
  /// LifeOS matches the watch instead of adding phone steps on top.
  Widget _stepSourceCard(TextTheme t) {
    final sources = gym.stepSources.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final picked = gym.pickedStepSource;
    Widget option(String? pkg, String title, String sub) {
      final on = picked == pkg;
      return ListTile(
        key: Key('step_source_${pkg ?? 'auto'}'),
        contentPadding: EdgeInsets.zero,
        title: Text(title, style: t.titleSmall),
        subtitle: Text(sub, style: t.bodySmall),
        trailing: Icon(
          on ? Icons.check_circle_rounded : Icons.circle_outlined,
          color: on ? gymAccent(context) : context.lc.muted,
        ),
        onTap: () => gym.setStepSource(pkg),
      );
    }

    final auto = gym.stepSource;
    return LCard(
      key: const Key('settings_step_source'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Steps come from', style: t.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Today, per app. Pick the one that matches your watch.',
            style: t.bodySmall,
          ),
          option(
            null,
            'Automatic (your watch)',
            auto == null
                ? 'No watch app found: Health Connect total'
                : stepSourceName(auto),
          ),
          for (final e in sources)
            option(
              e.key,
              stepSourceName(e.key),
              '${fmtInt(e.value)} steps today',
            ),
        ],
      ),
    );
  }

  Widget _syncCard(TextTheme t) {
    final s = gym.sync;
    final status = s == null
        ? 'This phone only.'
        : switch (s.status) {
            GymSyncStatus.signedOut => 'Sign in again to sync.',
            GymSyncStatus.offline => 'Offline. Saved on phone, will sync.',
            GymSyncStatus.error => s.message ?? 'Could not sync.',
            _ =>
              s.lastSyncAt == null
                  ? 'Not synced yet.'
                  : 'Last synced ${_ago(s.lastSyncAt!)}.',
          };
    return LCard(
      child: Row(
        children: [
          Expanded(child: Text(status, style: t.bodyMedium)),
          TextButton(
            key: const Key('settings_sync'),
            onPressed: s == null || s.running ? null : gym.refresh,
            child: const Text('Sync now'),
          ),
        ],
      ),
    );
  }

  Widget _backupCard(TextTheme t) {
    final b = gym.backup;
    if (b == null) {
      return const LCard(child: Text('Drive backup is not available here.'));
    }
    final connected = _driveConnected == true;
    return LCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            connected
                ? 'Encrypted backup in ${_driveEmail?.isNotEmpty == true ? _driveEmail : 'your Google Drive'} (hidden app folder), same sign-in as Money.'
                : 'Uses the same Google sign-in as Money. Only LifeOS can see the file, and it is encrypted on this phone first.',
            style: t.bodyMedium,
          ),
          const SizedBox(height: 6),
          Text(
            _lastBackup == null
                ? 'No Gym backup yet.'
                : 'Last backup ${_ago(_lastBackup!)}.',
            key: const Key('settings_backup_last'),
            style: t.bodySmall,
          ),
          if (_backupError != null) ...[
            const SizedBox(height: 4),
            Text('Last try: $_backupError', style: t.bodySmall),
          ],
          const SizedBox(height: 10),
          if (!connected)
            FilledButton.icon(
              onPressed: _backupBusy
                  ? null
                  : () => _backupAction(() async {
                      final e = await b.connect();
                      return 'Connected ${e ?? ''}'.trim();
                    }),
              icon: const Icon(Icons.add_to_drive_rounded),
              label: const Text('Connect Google Drive'),
            )
          else
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    key: const Key('settings_backup_now'),
                    onPressed: _backupBusy
                        ? null
                        : () => _backupAction(() async {
                            await b.backupNow();
                            return 'Gym backed up to Drive.';
                          }),
                    child: Text(_backupBusy ? 'Working…' : 'Back up now'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    key: const Key('settings_restore'),
                    onPressed: _backupBusy
                        ? null
                        : () => _backupAction(() async {
                            final n = await b.restore();
                            return n == null
                                ? 'No Gym backup in this Drive yet.'
                                : n == 0
                                ? 'This phone already had everything.'
                                : 'Restored $n records. Newer ones on this phone were kept.';
                          }),
                    child: const Text('Restore from Drive'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _ago(DateTime d) {
    final m = DateTime.now().difference(d).inMinutes;
    if (m < 1) return 'just now';
    if (m < 60) return '$m min ago';
    if (m < 60 * 24) return '${m ~/ 60} h ago';
    return '${m ~/ (60 * 24)} days ago';
  }
}

class _Label extends StatelessWidget {
  const _Label(this.title, this.why);
  final String title;
  final String? why;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        if (why != null)
          Text(why!, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row(this.title, this.child);
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleSmall),
        ),
        child,
      ],
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.value,
    required this.options,
    required this.onChanged,
    this.keyPrefix,
  });
  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;
  final String? keyPrefix;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final o in options.entries)
        ChoiceChip(
          key: keyPrefix == null ? null : Key('${keyPrefix}_${o.key}'),
          label: Text(o.value),
          selected: value == o.key,
          onSelected: (_) => onChanged(o.key),
        ),
    ],
  );
}

class _NumField extends StatefulWidget {
  const _NumField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.helper,
  });
  final String label;
  final double? value;
  final ValueChanged<double?> onChanged;
  final String? helper;
  @override
  State<_NumField> createState() => _NumFieldState();
}

class _NumFieldState extends State<_NumField> {
  late final _c = TextEditingController(
    text: widget.value == null ? '' : fmt1(widget.value!),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _c,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: widget.label,
      helperText: widget.helper,
      helperMaxLines: 2,
    ),
    onChanged: (s) {
      final v = s.trim().isEmpty ? null : double.tryParse(s.trim());
      if (s.trim().isEmpty || v != null) widget.onChanged(v);
    },
  );
}
