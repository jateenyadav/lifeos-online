import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/spendsense/widgets/buddy.dart';

void main() {
  final morning = DateTime(2026, 11, 16, 9);
  BuddyInputs inp({
    DateTime? now,
    bool tracking = true,
    bool hasTxns = true,
    int review = 0,
    int mi = 0,
    int me = 0,
    int ti = 0,
    int te = 0,
    bool hide = false,
  }) => BuddyInputs(
    now: now ?? morning,
    trackingOn: tracking,
    hasTransactions: hasTxns,
    reviewCount: review,
    monthIncomePaise: mi,
    monthExpensePaise: me,
    todayIncomePaise: ti,
    todayExpensePaise: te,
    hideAmounts: hide,
  );

  test('greeting follows the time of day', () {
    expect(buddyGreeting(DateTime(2026, 1, 1, 7)), 'Good morning');
    expect(buddyGreeting(DateTime(2026, 1, 1, 13)), 'Good afternoon');
    expect(buddyGreeting(DateTime(2026, 1, 1, 19)), 'Good evening');
    expect(buddyGreeting(DateTime(2026, 1, 1, 2)), 'Hey, night owl');
  });

  test('new user is asked to turn on tracking', () {
    final a = buddyAdvice(inp(tracking: false, hasTxns: false));
    expect(a.mood, BuddyMood.thinking);
    expect(a.message, contains('automatic tracking'));
  });

  test('review queue takes priority', () {
    final a = buddyAdvice(inp(review: 2, mi: 100, me: 500));
    expect(a.mood, BuddyMood.thinking);
    expect(a.message, contains('2 payments'));
    expect(buddyAdvice(inp(review: 1)).message, contains('1 payment I'));
  });

  test('no transactions → sleepy', () {
    expect(buddyAdvice(inp(hasTxns: false)).mood, BuddyMood.sleepy);
  });

  test('overspending → worried, with amount unless hidden', () {
    final a = buddyAdvice(inp(mi: 1000000, me: 1500000));
    expect(a.mood, BuddyMood.worried);
    expect(a.message, contains('₹'));
    expect(buddyAdvice(inp(mi: 1000000, me: 1500000, hide: true)).message, isNot(contains('₹')));
  });

  test('money in today → excited', () {
    expect(buddyAdvice(inp(mi: 500000, me: 1000, ti: 500000, te: 1000)).mood, BuddyMood.excited);
  });

  test('no spending today → happy', () {
    final a = buddyAdvice(inp(mi: 500000, me: 10000));
    expect(a.mood, BuddyMood.happy);
    expect(a.message, contains('No spending yet today'));
  });

  test('regular day shows month spend, masked when hidden', () {
    final a = buddyAdvice(inp(mi: 500000, me: 245000, te: 4500));
    expect(a.mood, BuddyMood.happy);
    expect(a.message, contains('₹2.4K'));
    expect(buddyAdvice(inp(mi: 500000, me: 245000, te: 4500, hide: true)).message, isNot(contains('₹')));
  });
}
