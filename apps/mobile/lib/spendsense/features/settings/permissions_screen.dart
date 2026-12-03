import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/host_app.dart';
import '../../data/repos/settings_repo.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../services/native_bridge.dart';
import '../../widgets/buddy.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';

/// Explains every permission in plain words and shows its live status.
class PermissionsScreen extends ConsumerStatefulWidget {
  const PermissionsScreen({super.key});
  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.invalidate(permissionStatusProvider);
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(permissionStatusProvider);
    final bridge = ref.read(nativeBridgeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Permissions')),
      body: AsyncBody<PermissionStatus>(
        value: status,
        builder: (s) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            BuddySays(
              mood: s.sms && s.notificationListener ? BuddyMood.excited : BuddyMood.thinking,
              message: s.sms && s.notificationListener
                  ? 'All set! I\'ll catch payments from SMS and payment apps for you.'
                  : 'Each permission is optional. Grant only what you want me to automate. Your SMS never leave this phone.',
            ),
            const SizedBox(height: 16),
            _PermCard(
              key: const Key('perm_sms'),
              icon: Icons.sms_outlined,
              title: 'Read bank SMS',
              granted: s.sms,
              why:
                  'Detects debits and credits from your bank\'s SMS alerts and imports past ones. OTPs, offers and personal messages are ignored and never stored.',
              limits:
                  'Works in the background and after the app is swiped away. Android stops delivery if you "Force stop" the app until you open it again.',
              action: () async {
                await bridge.requestSmsPermission();
                ref.invalidate(permissionStatusProvider);
              },
            ),
            _PermCard(
              key: const Key('perm_notif'),
              icon: Icons.notifications_active_outlined,
              title: 'Notification access',
              granted: s.notificationListener,
              why:
                  'Captures payments from Google Pay, PhonePe, Paytm and bank apps in real time — including UPI payments that send no SMS.',
              limits:
                  'Only payment/bank apps are read. Android asks you to enable this in system settings. UPI Lite may not notify for every payment; use screenshot import for those.',
              action: () => bridge.openNotificationListenerSettings(),
              actionLabel: 'Open settings',
            ),
            _ListenerHealth(status: s),
            _PermCard(
              key: const Key('perm_overlay'),
              icon: Icons.picture_in_picture_alt_outlined,
              title: 'Display over other apps',
              granted: s.overlay,
              why:
                  'Shows the floating "₹450 deducted · Paid to …" banner with quick category buttons right after a payment.',
              limits: 'Without it, a normal notification with category buttons is shown instead.',
              action: () => bridge.openOverlaySettings(),
              actionLabel: 'Open settings',
            ),
            _PermCard(
              key: const Key('perm_post'),
              icon: Icons.notification_add_outlined,
              title: 'Send notifications',
              granted: s.postNotifications,
              why: 'Fallback transaction alerts and a reminder when captured payments are waiting to be reviewed.',
              action: () async {
                await bridge.requestPostNotifications();
                ref.invalidate(permissionStatusProvider);
              },
            ),
            _PermCard(
              key: const Key('perm_battery'),
              icon: Icons.battery_saver_outlined,
              title: 'Unrestricted battery (recommended)',
              granted: s.batteryUnrestricted,
              why:
                  'Some phones (Xiaomi, Oppo, Vivo, Samsung…) aggressively stop background apps. Allowing unrestricted battery keeps capture reliable.',
              action: () => bridge.openBatterySettings(),
              actionLabel: 'Open settings',
            ),
            const _CaptureHereCard(),
            const SizedBox(height: 8),
            Text(
              'SpendSense never bypasses Android security, never reads other apps\' data and never sends SMS content anywhere.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _PermCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool granted;
  final String why;
  final String? limits;
  final VoidCallback action;
  final String actionLabel;
  const _PermCard({
    super.key,
    required this.icon,
    required this.title,
    required this.granted,
    required this.why,
    this.limits,
    required this.action,
    this.actionLabel = 'Allow',
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: cs.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
                  Chip(
                    label: Text(granted ? 'On' : 'Off'),
                    avatar: Icon(
                      granted ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 18,
                      color: granted ? Colors.green : cs.outline,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(why),
              if (limits != null) ...[
                const SizedBox(height: 6),
                Text(limits!, style: Theme.of(context).textTheme.bodySmall),
              ],
              if (!granted) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.tonal(onPressed: action, child: Text(actionLabel)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Explains why payment-app notifications might not be captured and offers fixes.
class _ListenerHealth extends ConsumerStatefulWidget {
  final PermissionStatus status;
  const _ListenerHealth({required this.status});
  @override
  ConsumerState<_ListenerHealth> createState() => _ListenerHealthState();
}

class _ListenerHealthState extends ConsumerState<_ListenerHealth> {
  bool _fixing = false;

  Future<void> _fix() async {
    setState(() => _fixing = true);
    await ref.read(nativeBridgeProvider).rebindNotificationListener();
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() => _fixing = false);
    ref.invalidate(permissionStatusProvider);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.status;
    final cs = Theme.of(context).colorScheme;
    final bridge = ref.read(nativeBridgeProvider);
    final small = Theme.of(context).textTheme.bodySmall;
    String when(DateTime? t) => t == null ? 'not yet' : '${Fmt.relativeDay(t)}, ${Fmt.time(t)}';

    final Widget body;
    if (!s.notificationListener) {
      body = Column(
        key: const Key('listener_restricted_help'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Switch greyed out or says "Restricted setting"?', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            'Android 13+ blocks this for apps installed from an APK file. Open App info → ⋮ (top right) → '
            '"Allow restricted settings", then come back and turn on Notification access.',
            style: small,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: bridge.openAppInfo,
              icon: const Icon(Icons.info_outline),
              label: const Text('Open App info'),
            ),
          ),
        ],
      );
    } else if (!s.listenerRunning) {
      body = Column(
        key: const Key('listener_not_running'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: cs.error),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Access is on, but Android has not started the reader',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'This often happens after an app update. Tap "Fix it". If it stays red, open settings, '
            'turn SpendSense off and on again, and set battery to Unrestricted.',
            style: small,
          ),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.tonalIcon(
                key: const Key('listener_fix'),
                onPressed: _fixing ? null : _fix,
                icon: const Icon(Icons.build_circle_outlined),
                label: Text(_fixing ? 'Fixing…' : 'Fix it'),
              ),
              TextButton(onPressed: bridge.openNotificationListenerSettings, child: const Text('Open settings')),
            ],
          ),
        ],
      );
    } else {
      body = Row(
        key: const Key('listener_running'),
        children: [
          Icon(Icons.check_circle, color: AppTheme.income, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Reader running · last payment-app alert ${when(s.lastPaymentNotificationAt)} · '
              'last captured ${when(s.lastCapturedAt)}',
              style: small,
            ),
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: body),
    );
  }
}

/// "Read payments on this phone" — off when the partner app on this phone
/// already reads them (Drive sync brings them here), so nothing is counted twice.
class _CaptureHereCard extends ConsumerWidget {
  const _CaptureHereCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(captureHereProvider).valueOrNull ?? true;
    final partner = ref.watch(partnerInstalledProvider).valueOrNull ?? false;
    final other = HostApp.current.otherName;
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SwitchListTile(
        key: const Key('capture_here'),
        secondary: const Icon(Icons.bolt),
        title: Text('Read payments in ${HostApp.current.name}'),
        subtitle: Text(
          partner
              ? (on
                    ? '$other is also on this phone. If it reads payments too, turn this off so nothing is counted twice: sync brings $other\'s payments here.'
                    : '$other reads payments on this phone; Drive sync brings them here.')
              : 'SMS and payment-app alerts are read on this phone.',
        ),
        value: on,
        onChanged: (v) async {
          await ref.read(settingsRepoProvider).setBool(SettingKeys.captureHere, v);
          await ref.read(nativeBridgeProvider).setCaptureEnabled(v);
          ref.invalidate(captureHereProvider);
        },
      ),
    );
  }
}
