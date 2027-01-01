import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../widgets/motion.dart';
import '../../widgets/ui.dart';
import '../gym_controller.dart';
import '../health/gym_health.dart';
import 'connect_watch_screen.dart';
import 'widgets.dart';

/// Gym → Workout → "From my watch": the watch's workouts of the last two
/// weeks (Health Connect). One tap saves one as a Gym session.
class WatchImportScreen extends StatefulWidget {
  const WatchImportScreen({super.key, required this.gym});
  final GymController gym;

  @override
  State<WatchImportScreen> createState() => _WatchImportScreenState();
}

class _WatchImportScreenState extends State<WatchImportScreen> {
  GymController get gym => widget.gym;
  List<WatchWorkout>? _list;
  final _adding = <WatchWorkout>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = gym.hcGranted ? await gym.watchWorkouts() : <WatchWorkout>[];
    if (mounted) setState(() => _list = list);
  }

  Future<void> _add(WatchWorkout w) async {
    setState(() => _adding.add(w));
    await gym.addWatchWorkout(w);
    if (!mounted) return;
    setState(() => _adding.remove(w));
    snack(context, '${w.name} added to your workouts.');
  }

  Future<void> _connect() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => ConnectWatchScreen(gym: gym)));
    if (mounted) {
      setState(() => _list = null);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(title: const Text('From my watch')),
    body: AuroraBackground(
      intensity: .6,
      child: AnimatedBuilder(
        animation: gym,
        builder: (context, _) => RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: _body(context),
          ),
        ),
      ),
    ),
  );

  List<Widget> _body(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (!gym.hcGranted) {
      return [
        const EmptyState(
          icon: Icons.watch_rounded,
          title: 'Connect your watch first.',
          detail:
              'LifeOS reads workouts your watch saved to Health Connect. It only reads.',
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('watch_connect'),
          onPressed: _connect,
          icon: const Icon(Icons.watch_rounded),
          label: const Text('Connect your watch'),
        ),
      ];
    }
    final list = _list;
    if (list == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (list.isEmpty) {
      return const [
        EmptyState(
          title: 'No watch workouts yet.',
          detail:
              'Start a workout on your watch. When the watch app syncs, it shows up here. Pull down to check again.',
        ),
      ];
    }
    return [
      Text('Last 14 days. Tap Add to save one.', style: t.bodySmall),
      const SizedBox(height: 12),
      for (final w in list) _tile(context, w),
    ];
  }

  Widget _tile(BuildContext context, WatchWorkout w) {
    final t = Theme.of(context).textTheme;
    final added = gym.sessionFor(w) != null;
    final busy = _adding.contains(w);
    final parts = [
      _when(w.start),
      '${w.minutes} min',
      if (w.kcal != null) '${w.kcal} kcal',
      if (w.distanceM != null) '${(w.distanceM! / 1000).toStringAsFixed(1)} km',
    ];
    return LCard(
      key: Key('watch_${w.start.millisecondsSinceEpoch}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      child: Row(
        children: [
          const IconTile(Icons.watch_rounded, color: LifeColors.gym),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(w.name, style: t.titleSmall),
                Text(parts.join(' · '), style: t.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (added)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_rounded, color: gymInk(context), size: 20),
                const SizedBox(width: 4),
                Text('Added', style: t.labelLarge),
              ],
            )
          else
            FilledButton(
              key: Key('watch_add_${w.start.millisecondsSinceEpoch}'),
              onPressed: busy ? null : () => _add(w),
              child: Text(busy ? '…' : 'Add'),
            ),
        ],
      ),
    );
  }

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _when(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}, $h:$m ${d.hour < 12 ? 'am' : 'pm'}';
  }
}
