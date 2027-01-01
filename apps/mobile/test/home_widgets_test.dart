import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/home_widgets/home_widgets.dart';

void main() {
  // Tuesday 8 Dec 2026 (weekday % 7 == 2).
  final now = DateTime(2026, 12, 8, 9, 5);
  Map<String, dynamic> usual(String t, {bool done = false, List<int>? days}) =>
      {
        'title': t,
        'days': days ?? [0, 1, 2, 3, 4, 5, 6],
        'completedDates': done ? ['2026-12-08'] : <String>[],
      };

  test('today\'s usuals: what is left comes first, other days left out', () {
    final s = widgetSnapshot(
      now: now,
      routines: [
        usual('Vitamin D', done: true),
        usual('Water'),
        usual('Sunday only', days: [0]),
      ],
      notes: [
        {'kind': 'reminder', 'dueDate': '2026-12-08', 'title': 'Pay rent'},
        {'kind': 'reminder', 'dueDate': '2026-12-20', 'title': 'Later'},
        {'kind': 'reminder', 'dueDate': '2026-12-01', 'completed': true},
      ],
    );
    expect(s['date'], '2026-12-08');
    expect(s['month'], '2026-12');
    expect(s['updated'], '09:05');
    expect(s['usualsDone'], 1);
    expect(s['usualsTotal'], 2);
    expect(s['usuals'], [
      {'t': 'Water', 'd': false},
      {'t': 'Vitamin D', 'd': true},
    ]);
    expect(s['remindersDue'], 1);
    expect(s['line'], '1 usual left today');
    expect(s.containsKey('spentToday'), isFalse);
  });

  test('money and gym lines; hidden amounts stay hidden', () {
    const money = WidgetMoney(
      spentTodayPaise: 34000,
      spentMonthPaise: 511600,
      topCategory: 'Food',
      topCategoryPaise: 150000,
      lastName: 'Swiggy',
      lastPaise: 30000,
    );
    const gym = WidgetGym(
      doneToday: true,
      weekStreak: 3,
      daysThisWeek: 2,
      perWeek: 4,
      steps: 6240,
      dayNumber: 12,
    );
    final s = widgetSnapshot(
      now: now,
      routines: const [],
      notes: const [],
      money: money,
      gym: gym,
    );
    expect(s['spentToday'], '₹340');
    expect(s['spentMonth'], '₹5,116');
    expect(s['monthName'], 'December');
    expect(s['topCat'], 'Top: Food ₹1,500');
    expect(s['last'], 'Swiggy · ₹300');
    expect(s['day'], 'DAY 12');
    expect(s['gymDone'], true);
    expect(s['gymWeek'], '2 of 4 this week');
    expect(s['steps'], '6,240 steps');
    expect(s['line'], 'A calm day so far.');

    final hidden = widgetSnapshot(
      now: now,
      routines: const [],
      notes: const [],
      money: money,
      hideAmounts: true,
    );
    expect(hidden['spentToday'], '₹ ••••');
    expect(hidden['last'], 'Swiggy · ₹ ••••');
    expect('$hidden'.contains('340'), isFalse);
  });

  test('more than six usuals: six shown, the rest counted', () {
    final s = widgetSnapshot(
      now: now,
      routines: [for (var i = 0; i < 8; i++) usual('U$i')],
      notes: const [],
    );
    expect((s['usuals'] as List).length, 6);
    expect(s['usualsMore'], 2);
  });

  test('widget taps map to actions; anything else is ignored', () {
    expect(WidgetAction.parse('widget:payment'), WidgetAction.payment);
    expect(WidgetAction.parse('widget:gym_start'), WidgetAction.gymStart);
    expect(WidgetAction.parse('gym'), isNull);
    expect(WidgetAction.parse('widget:nope'), isNull);
    expect(WidgetAction.parse(null), isNull);
  });
}
