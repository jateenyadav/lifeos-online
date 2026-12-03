import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class Fmt {
  static final _day = DateFormat('d MMM yyyy');
  static final _dayShort = DateFormat('d MMM');
  static final _time = DateFormat('h:mm a');
  static final _month = DateFormat('MMMM yyyy');
  static final _monthShort = DateFormat('MMM');

  static String day(DateTime d) => _day.format(d);
  static String dayShort(DateTime d) => _dayShort.format(d);
  static String time(DateTime d) => _time.format(d);
  static String dateTime(DateTime d) => '${_dayShort.format(d)}, ${_time.format(d)}';
  static String month(DateTime d) => _month.format(d);
  static String monthShort(DateTime d) => _monthShort.format(d);

  static String relativeDay(DateTime d, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final that = DateTime(d.year, d.month, d.day);
    final diff = today.difference(that).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7 && diff > 0) return DateFormat('EEEE').format(d);
    return d.year == n.year ? _dayShort.format(d) : _day.format(d);
  }
}

DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month);
DateTime startOfNextMonth(DateTime d) => DateTime(d.year, d.month + 1);

Color colorFromInt(int v) => Color(v);
