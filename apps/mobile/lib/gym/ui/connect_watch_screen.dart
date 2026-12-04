import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../widgets/motion.dart';
import '../../widgets/ui.dart';
import '../data/models.dart';
import '../gym_controller.dart';
import '../health/gym_health.dart';
import 'widgets.dart';

/// Explain first, then ask (docs/GYM.md §8). Read-only access.
class ConnectWatchScreen extends StatelessWidget {
  const ConnectWatchScreen({super.key, required this.gym});
  final GymController gym;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: gym,
    builder: (context, _) {
      final t = Theme.of(context).textTheme;
      final state = gym.hcState;
      final h = gym.repos.healthOn(gym.today);
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Connect your watch')),
        body: AuroraBackground(
          intensity: .6,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              LCard(
                hero: true,
                child: Row(
                  children: [
                    const IconTile(
                      Icons.watch_rounded,
                      color: LifeColors.gym,
                      size: 52,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'LifeOS can read steps, heart rate, calories and workouts from your watch through Health Connect. It only reads; it never changes your health data.',
                        style: t.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
              const SectionHeader('Why we ask'),
              Text(
                'Steps fill your steps ring. Heart rate during a workout gives a better calorie estimate. '
                'Calories burned help compare with what you ate. The numbers stay on this phone and in your '
                'own LifeOS account, so the website can show them.',
                style: t.bodyMedium,
              ),
              const SectionHeader('CMF Watch Pro 2 (Nothing X app)'),
              _Step(
                1,
                'Open the Nothing X app (or the CMF Watch app) on this phone.',
              ),
              _Step(
                2,
                'Go to Settings → Health Connect and turn on syncing. Allow steps, heart rate, calories and exercise.',
              ),
              _Step(3, 'Come back here and tap "Allow Health Connect" below.'),
              const SizedBox(height: 8),
              LCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          gym.hcGranted
                              ? Icons.check_circle_rounded
                              : Icons.health_and_safety_outlined,
                          color: gym.hcGranted
                              ? context.lc.ink(
                                  context.lc.tone(LifeColors.money),
                                )
                              : context.lc.muted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            key: const Key('hc_status'),
                            switch (state) {
                              _ when gym.hcGranted =>
                                'Health Connect is connected.',
                              HealthConnectState.available =>
                                'Health Connect is ready. LifeOS needs your OK.',
                              HealthConnectState.needsUpdate =>
                                'Health Connect needs an update.',
                              HealthConnectState.unavailable =>
                                'Health Connect is not on this phone yet.',
                            },
                            style: t.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    if (h != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Today: ${fmtInt(h.steps)} steps (${h.source == 'health_connect' ? 'watch' : 'phone'})',
                        style: t.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (state == HealthConnectState.available)
                      FilledButton.icon(
                        key: const Key('hc_connect'),
                        onPressed: () async {
                          final ok = await gym.connectHealth();
                          if (context.mounted && !ok) {
                            snack(
                              context,
                              'Nothing was allowed. You can try again any time.',
                            );
                          }
                        },
                        icon: const Icon(Icons.link_rounded),
                        label: Text(
                          gym.hcGranted
                              ? 'Check permissions again'
                              : 'Allow Health Connect',
                        ),
                      )
                    else
                      FilledButton.icon(
                        key: const Key('hc_install'),
                        onPressed: () async {
                          await gym.healthSource.install();
                          await gym.refresh();
                        },
                        icon: const Icon(Icons.download_rounded),
                        label: Text(
                          state == HealthConnectState.needsUpdate
                              ? 'Update Health Connect'
                              : 'Get Health Connect',
                        ),
                      ),
                  ],
                ),
              ),
              const SectionHeader('No watch?'),
              Text(
                "This phone can count steps by itself. It needs the \"Physical activity\" permission and counts from midnight.",
                style: t.bodyMedium,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('phone_steps'),
                onPressed: gym.phoneStepsAllowed ? null : gym.allowPhoneSteps,
                icon: Icon(
                  gym.phoneStepsAllowed
                      ? Icons.check_rounded
                      : Icons.directions_walk_rounded,
                ),
                label: Text(
                  gym.phoneStepsAllowed
                      ? 'Phone step counter is on'
                      : 'Use the phone step counter',
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Last 7 days: ${[for (var i = 6; i >= 0; i--) gym.repos.healthOn(dateKey(gym.clock().subtract(Duration(days: i))))?.steps ?? 0].map(fmtInt).join(' · ')}',
                style: t.bodySmall,
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Step extends StatelessWidget {
  const _Step(this.n, this.text);
  final int n;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: gymAccent(context).withValues(alpha: .18),
          child: Text(
            '$n',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: gymInk(context)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    ),
  );
}
