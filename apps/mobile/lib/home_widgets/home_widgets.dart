import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gym/gym_controller.dart';
import '../gym/logic.dart' as gym_logic;
import '../gym/ui/widgets.dart' show fmtInt;
import '../gym/xp.dart' as xp;
import '../spendsense/core/format.dart' show startOfMonth;
import '../spendsense/core/money.dart';
import '../spendsense/data/db/database.dart' show TxnRow;
import '../spendsense/data/repos/mappers.dart';
import '../spendsense/domain/models.dart' show TxnStatus;
import '../spendsense/providers.dart';
import '../workspaces/utils.dart';
import '../workspaces/workspace_controller.dart';

/// Home-screen widgets (Today, Money, Daily usuals, Gym, Quick add).
///
/// The phone's widgets only draw a small snapshot that this file writes
/// (android/.../widgets/LifeWidgets.kt). Taps open LifeOS with a
/// `widget:ACTION` request, handled by HomeScreen.
abstract interface class HomeWidgetsChannel {
  Future<void> publish(String json);
  Future<void> clear();

  /// Asks the launcher to place one widget ([HomeWidgetKind.id]); false
  /// when the launcher cannot (then the person adds it from the launcher).
  Future<bool> pin(String kind);
}

/// The five widgets, as listed in More → Home-screen widgets.
enum HomeWidgetKind {
  today('today', 'Today', 'Usuals, spent today and gym, at a glance'),
  money('money', 'Money', 'Spent today and this month, + Payment and Scan'),
  usuals('usuals', 'Daily usuals', 'Today\'s usuals with ticks, and reminders'),
  gym('gym', 'Gym', 'Done today, week streak and steps'),
  quick('quick', 'Quick add', 'Payment, note, usual or workout in one tap');

  const HomeWidgetKind(this.id, this.title, this.detail);
  final String id;
  final String title;
  final String detail;
}

class MethodChannelHomeWidgets implements HomeWidgetsChannel {
  static const _c = MethodChannel('lifeos/widgets');
  @override
  Future<void> publish(String json) async {
    try {
      await _c.invokeMethod('publish', {'json': json});
    } catch (_) {}
  }

  @override
  Future<void> clear() async {
    try {
      await _c.invokeMethod('clear');
    } catch (_) {}
  }

  @override
  Future<bool> pin(String kind) async {
    try {
      return await _c.invokeMethod<bool>('pin', {'kind': kind}) ?? false;
    } catch (_) {
      return false;
    }
  }
}

/// Tests replace this; elsewhere it is the Android channel.
HomeWidgetsChannel homeWidgetsChannel = MethodChannelHomeWidgets();

/// Widget actions a tap can ask for.
enum WidgetAction {
  today,
  habits,
  money,
  payment,
  scan,
  gym,
  gymStart,
  note,
  usual,
  workout;

  static WidgetAction? parse(String? request) => switch (request) {
    'widget:today' => today,
    'widget:habits' => habits,
    'widget:money' => money,
    'widget:payment' => payment,
    'widget:scan' => scan,
    'widget:gym' => gym,
    'widget:gym_start' => gymStart,
    'widget:note' => note,
    'widget:usual' => usual,
    'widget:workout' => workout,
    _ => null,
  };
}

/// Money numbers for the widgets.
class WidgetMoney {
  const WidgetMoney({
    required this.spentTodayPaise,
    required this.spentMonthPaise,
    this.topCategory,
    this.topCategoryPaise = 0,
    this.lastName,
    this.lastPaise = 0,
  });
  final int spentTodayPaise;
  final int spentMonthPaise;
  final String? topCategory;
  final int topCategoryPaise;
  final String? lastName;
  final int lastPaise;
}

/// Gym numbers for the widgets.
class WidgetGym {
  const WidgetGym({
    required this.doneToday,
    required this.weekStreak,
    required this.daysThisWeek,
    required this.perWeek,
    required this.steps,
    required this.dayNumber,
    this.nudge,
  });
  final bool doneToday;
  final int weekStreak;
  final int daysThisWeek;
  final int perWeek;
  final int steps;
  final int dayNumber;
  final String? nudge;
}

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// The snapshot the widgets draw. Pure, so tests can check it.
Map<String, Object?> widgetSnapshot({
  required DateTime now,
  required List<Map<String, dynamic>> routines,
  required List<Map<String, dynamic>> notes,
  WidgetMoney? money,
  WidgetGym? gym,
  bool hideAmounts = false,
}) {
  final today = dateKey(now);
  String amount(int paise) => hideAmounts ? '₹ ••••' : Money.format(paise);
  final due = routines.where((r) => dueOn(r, today)).toList()
    // Not done first, so the widget shows what is left.
    ..sort((a, b) {
      final d = (isDone(a, today) ? 1 : 0) - (isDone(b, today) ? 1 : 0);
      return d != 0 ? d : '${a['title']}'.compareTo('${b['title']}');
    });
  final done = due.where((r) => isDone(r, today)).length;
  final reminders = notes
      .where(
        (n) =>
            n['kind'] == 'reminder' &&
            n['archived'] != true &&
            n['completed'] != true &&
            (n['dueDate'] as String? ?? '9').compareTo(today) <= 0,
      )
      .length;
  final left = due.length - done;
  final line = left > 0
      ? (left == 1 ? '1 usual left today' : '$left usuals left today')
      : reminders > 0
      ? (reminders == 1 ? '1 reminder due' : '$reminders reminders due')
      : due.isNotEmpty
      ? 'All done today. Nice work.'
      : 'A calm day so far.';
  return {
    'v': 1,
    'date': today,
    'month':
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}',
    'updated':
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
    'line': line,
    'usualsDone': done,
    'usualsTotal': due.length,
    'usualsMore': due.length > 6 ? due.length - 6 : 0,
    'usuals': [
      for (final r in due.take(6))
        {'t': '${r['title'] ?? 'Usual'}', 'd': isDone(r, today)},
    ],
    'remindersDue': reminders,
    if (money != null) ...{
      'spentToday': amount(money.spentTodayPaise),
      'spentMonth': amount(money.spentMonthPaise),
      'monthName': _monthNames[now.month - 1],
      if (money.topCategory != null)
        'topCat': 'Top: ${money.topCategory} ${amount(money.topCategoryPaise)}',
      if (money.lastName != null)
        'last': '${money.lastName} · ${amount(money.lastPaise)}',
    },
    if (gym != null) ...{
      'day': 'DAY ${gym.dayNumber}',
      'gymDone': gym.doneToday,
      'gymStreak': gym.weekStreak,
      'gymWeek': '${gym.daysThisWeek} of ${gym.perWeek} this week',
      'steps': gym.steps > 0 ? '${fmtInt(gym.steps)} steps' : null,
      'gymNudge': gym.nudge,
    },
  };
}

/// Money numbers from this month's rows (same rules as the Money screens:
/// cleared payments, no self transfers, refunds taken off).
WidgetMoney widgetMoneyFrom(
  MonthData data,
  DateTime now,
  String? Function(int? categoryId) categoryName,
) {
  var today = 0;
  TxnRow? last;
  for (final r in data.rows) {
    if (r.isTransfer || r.stat != TxnStatus.cleared) continue;
    final sameDay =
        r.occurredAt.year == now.year &&
        r.occurredAt.month == now.month &&
        r.occurredAt.day == now.day;
    if (!r.isCredit) {
      if (sameDay) today += r.ownPaise;
      if (last == null || r.occurredAt.isAfter(last.occurredAt)) last = r;
    } else if (r.isRefund && sameDay) {
      today -= r.ownPaise;
    }
  }
  final spend = data.categorySpend().entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final top = spend.isEmpty ? null : spend.first;
  return WidgetMoney(
    spentTodayPaise: today < 0 ? 0 : today,
    spentMonthPaise: data.totals.expensePaise - data.totals.refundPaise,
    topCategory: top == null
        ? null
        : (categoryName(top.key) ?? 'Uncategorised'),
    topCategoryPaise: top?.value ?? 0,
    lastName: last == null
        ? null
        : (last.merchantRaw ?? last.note ?? 'Payment'),
    lastPaise: last?.ownPaise ?? 0,
  );
}

WidgetGym widgetGymFrom(GymController gym) {
  final now = gym.clock();
  final days = gym_logic.gymDates(gym.repos);
  final monday = gym_logic.mondayOf(now);
  var week = 0;
  for (var i = 0; i < 7; i++) {
    if (days.contains(
      dateKey(DateTime(monday.year, monday.month, monday.day + i)),
    )) {
      week++;
    }
  }
  final done = gym.repos.gymDone(gym.today);
  return WidgetGym(
    doneToday: done,
    weekStreak: gym_logic.weekStreak(days, gym.profile.gymDaysPerWeek, now),
    daysThisWeek: week,
    perWeek: gym.profile.gymDaysPerWeek,
    steps: gym_logic.stepsOn(gym.repos, gym.today),
    dayNumber: xp.dayNumber(gym.repos, now),
    nudge: gym_logic.nudgeLine(gym.profile.nudge, now, doneToday: done),
  );
}

/// Keeps the phone's widgets up to date while LifeOS runs. Draws nothing.
class HomeWidgetsPublisher extends ConsumerStatefulWidget {
  const HomeWidgetsPublisher({
    super.key,
    required this.store,
    required this.gym,
    this.now = DateTime.now,
  });
  final WorkspaceController store;
  final GymController gym;
  final DateTime Function() now;

  @override
  ConsumerState<HomeWidgetsPublisher> createState() =>
      _HomeWidgetsPublisherState();
}

class _HomeWidgetsPublisherState extends ConsumerState<HomeWidgetsPublisher>
    with WidgetsBindingObserver {
  Timer? _debounce;
  String? _sent;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.store.addListener(_schedule);
    widget.gym.addListener(_schedule);
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Leaving the app: send at once (the clock may have moved on too).
    if (state == AppLifecycleState.paused) _publish();
    if (state == AppLifecycleState.resumed) _schedule();
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _publish);
  }

  void _publish() {
    if (!mounted || !widget.store.loaded) return;
    final now = widget.now();
    final month = ref.read(monthDataProvider(startOfMonth(now))).valueOrNull;
    final cats = ref.read(categoryMapProvider);
    final json = jsonEncode(
      widgetSnapshot(
        now: now,
        routines: widget.store.data['routines'] ?? const [],
        notes: widget.store.data['notes'] ?? const [],
        money: month == null
            ? null
            : widgetMoneyFrom(month, now, (id) => cats[id]?.name),
        gym: widgetGymFrom(widget.gym),
        hideAmounts: ref.read(hideAmountsProvider),
      ),
    );
    // Same content apart from the time stamp: nothing to redraw.
    final key = json.replaceFirst(RegExp(r'"updated":"[^"]*"'), '');
    if (key == _sent) return;
    _sent = key;
    unawaited(homeWidgetsChannel.publish(json));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.store.removeListener(_schedule);
    widget.gym.removeListener(_schedule);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.now();
    // Money changes (new payment, SMS, sync) redraw the widgets too.
    ref.listen(monthDataProvider(startOfMonth(now)), (_, _) => _schedule());
    ref.listen(categoryMapProvider, (_, _) => _schedule());
    ref.listen(hideAmountsProvider, (_, _) => _schedule());
    return const SizedBox.shrink();
  }
}

@visibleForTesting
void resetHomeWidgetsChannel() =>
    homeWidgetsChannel = MethodChannelHomeWidgets();
