import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/look_shapes.dart';
import '../../theme/tokens.dart';
import '../../widgets/look_fx.dart';
import '../../widgets/motion.dart';
import '../gym_controller.dart';
import '../xp.dart';
import 'calendar_tab.dart';
import 'connect_watch_screen.dart';
import 'food_tab.dart';
import 'progress_tab.dart';
import 'settings_screen.dart';
import 'today_tab.dart';
import 'widgets.dart';
import 'workout_tab.dart';

/// The Gym space: Today, Workout, Food, Progress, Calendar (docs/GYM.md §9).
class GymSpace extends StatefulWidget {
  const GymSpace({super.key, required this.gym, this.initialTab = 0});
  final GymController gym;
  final int initialTab;

  static const tabs = [
    (Icons.today_rounded, 'Today'),
    (Icons.fitness_center_rounded, 'Workout'),
    (Icons.restaurant_rounded, 'Food'),
    (Icons.show_chart_rounded, 'Progress'),
    (Icons.calendar_month_rounded, 'Calendar'),
  ];

  /// Open request that shows the Workout tab (exercise picker, watch import).
  static const workoutOpen = 'gym_workout';

  @override
  State<GymSpace> createState() => _GymSpaceState();
}

class _GymSpaceState extends State<GymSpace> {
  late int _tab = widget.initialTab;
  GymController get gym => widget.gym;

  /// Last level seen, for the Level Up banner.
  int? _level;

  void _watchLevel(XpLevel xp) {
    final before = _level;
    _level = xp.level;
    if (before != null && xp.level > before && context.lc.arcade) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showLevelUp(context, xp.level);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    gym.openRequest.addListener(_open);
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void dispose() {
    gym.openRequest.removeListener(_open);
    super.dispose();
  }

  void _open() {
    final o = gym.openRequest.value;
    if (o == null || !mounted) return;
    gym.openRequest.value = null;
    if (o == 'gym_health') {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => ConnectWatchScreen(gym: gym)));
    } else if (o == GymSpace.workoutOpen) {
      setState(() => _tab = 1);
    } else {
      setState(() => _tab = 0);
    }
  }

  void _select(int i) {
    if (i == _tab) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = i);
  }

  Widget _content() => switch (_tab) {
    0 => GymTodayTab(gym: gym, onTab: _select),
    1 => GymWorkoutTab(gym: gym),
    2 => GymFoodTab(gym: gym),
    3 => GymProgressTab(gym: gym),
    _ => GymCalendarTab(gym: gym),
  };

  Widget _settingsButton() => IconButton(
    key: const Key('gym_settings'),
    tooltip: 'Gym settings',
    onPressed: () => Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => GymSettingsScreen(gym: gym))),
    icon: const Icon(Icons.tune_rounded),
  );

  /// Beast: "DAY N" over the outlined marquee. Level Up: "LVL N TITLE" with
  /// the XP bar under it (docs/design/LOOKS.md §4).
  Widget _lookHeader(XpLevel xp) {
    final c = context.lc;
    final t = Theme.of(context).textTheme;
    if (c.beast) {
      final day = dayNumber(gym.repos, gym.clock());
      final display = t.displaySmall!.copyWith(fontSize: 44, height: 1);
      return Stack(
        children: [
          const Positioned.fill(child: BeastMarquee()),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        label: 'Gym, day $day',
                        excludeSemantics: true,
                        child: Wrap(
                          children: [
                            Text('DAY ', style: display),
                            CountUp(
                              day,
                              textKey: const Key('gym_day_number'),
                              style: display.copyWith(color: c.link),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'LVL ${xp.level} ${xp.title.toUpperCase()} · ${xp.into} / ${xp.span} XP',
                        key: const Key('gym_level'),
                        style: t.labelMedium?.copyWith(color: c.link),
                      ),
                      const SizedBox(height: 2),
                      SyncLine(gym: gym),
                    ],
                  ),
                ),
                _settingsButton(),
              ],
            ),
          ),
        ],
      );
    }
    final head = t.headlineMedium!.copyWith(fontSize: 15);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  label: 'Gym, level ${xp.level} ${xp.title}',
                  excludeSemantics: true,
                  child: Wrap(
                    children: [
                      Text('LVL ', style: head),
                      CountUp(
                        xp.level,
                        textKey: const Key('gym_level'),
                        style: head,
                      ),
                      Text(' ${xp.title.toUpperCase()}', style: head),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'XP ${xp.into} / ${xp.span}',
                  key: const Key('gym_xp'),
                  style: t.labelLarge?.copyWith(
                    fontSize: 9,
                    color: c.ink(LifeColors.pixelGreen),
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: GymBar(value: xp.progress, color: c.xp),
                ),
                const SizedBox(height: 6),
                SyncLine(gym: gym),
              ],
            ),
          ),
          _settingsButton(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final reduce = context.reduceMotion;
    final classic = context.lc.classic;
    return AnimatedBuilder(
      animation: gym,
      builder: (context, _) {
        final xp = classic ? null : xpOf(gym.repos);
        if (xp != null) _watchLevel(xp);
        return Column(
          children: [
            if (xp != null)
              _lookHeader(xp)
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text('Gym', style: t.headlineLarge),
                          ),
                          const SizedBox(height: 4),
                          SyncLine(gym: gym),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('gym_settings'),
                      tooltip: 'Gym settings',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => GymSettingsScreen(gym: gym),
                        ),
                      ),
                      icon: const Icon(Icons.tune_rounded),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: ListView(
                key: const Key('gym_tabs'),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (var i = 0; i < GymSpace.tabs.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _TabPill(
                        icon: GymSpace.tabs[i].$1,
                        label: GymSpace.tabs[i].$2,
                        selected: i == _tab,
                        onTap: () => _select(i),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: RefreshIndicator(
                key: const Key('gym_refresh'),
                color: gymAccent(context),
                onRefresh: gym.refresh,
                child: AnimatedSwitcher(
                  duration: reduce
                      ? Duration.zero
                      : classic
                      ? Motion.enter
                      : const Duration(milliseconds: 200),
                  reverseDuration: reduce
                      ? Duration.zero
                      : classic
                      ? Motion.exit
                      : const Duration(milliseconds: 140),
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, .02),
                        end: Offset.zero,
                      ).animate(a),
                      child: child,
                    ),
                  ),
                  child: ListView(
                    key: ValueKey('gym-tab-$_tab'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 130),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 850),
                          child: _content(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Beast: lime parallelogram. Level Up: yellow pixel block.
  Widget _look(BuildContext context, LifeColors c) {
    final on = c.arcade ? LifeColors.pixelYellow : LifeColors.lime;
    final style = c.arcade
        ? const TextStyle(fontFamily: 'PressStart2P', fontSize: 9, height: 1.4)
        : const TextStyle(
            fontFamily: 'Archivo',
            fontWeight: FontWeight.w900,
            fontSize: 13,
            letterSpacing: .8,
          );
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        scale: c.arcade ? 1 : .96,
        child: GestureDetector(
          key: Key('gym_tab_${label.toLowerCase()}'),
          onTap: onTap,
          child: Container(
            margin: c.arcade ? const EdgeInsets.all(3) : EdgeInsets.zero,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: c.arcade
                ? BoxDecoration(
                    // Light: white blocks in a black pixel edge.
                    color: selected ? on : c.well,
                    boxShadow: selected || !c.dark
                        ? LifeColors.pixelFrame(3)
                        : null,
                  )
                : ShapeDecoration(
                    color: selected ? on : c.surface,
                    shape: selected
                        ? SkewBorder(side: c.fillEdge)
                        : RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                            side: BorderSide(color: c.border),
                          ),
                  ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? const Color(0xFF000000) : c.muted,
                ),
                const SizedBox(width: 6),
                Text(
                  label.toUpperCase(),
                  style: style.copyWith(
                    color: selected ? const Color(0xFF000000) : c.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    if (!c.classic) return _look(context, c);
    final pill = c.dark ? gymColor : Color.lerp(gymColor, Colors.black, .3)!;
    final ink = c.dark ? const Color(0xFF07101F) : Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        child: GestureDetector(
          key: Key('gym_tab_${label.toLowerCase()}'),
          onTap: onTap,
          child: AnimatedContainer(
            duration: context.reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: selected ? pill : c.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: selected ? pill : c.border),
              boxShadow: selected && c.dark
                  ? [
                      BoxShadow(
                        color: pill.withValues(alpha: .4),
                        blurRadius: 16,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: selected ? ink : c.muted),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: selected ? ink : c.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
