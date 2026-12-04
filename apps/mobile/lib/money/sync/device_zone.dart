/// The phone's IANA time zone for the `device/me` record, worked out from
/// the zone name and UTC offset Dart reports (no plugin needed). Falls back
/// to Asia/Kolkata.
String deviceTimeZone([DateTime? at]) {
  final now = at ?? DateTime.now();
  return zoneFor(now.timeZoneName, now.timeZoneOffset);
}

String zoneFor(String name, Duration offset) {
  if (name.contains('/') &&
      !name.startsWith('GMT') &&
      !name.startsWith('UTC')) {
    return name;
  }
  final named = _names[name.toUpperCase()];
  if (named != null) return named;
  final minutes = offset.inMinutes;
  final odd = _offsets[minutes];
  if (odd != null) return odd;
  if (minutes == 0) return 'UTC';
  if (minutes % 60 == 0 && minutes.abs() <= 14 * 60) {
    // POSIX sign: Etc/GMT-5 is UTC+5.
    final h = minutes ~/ 60;
    return h > 0 ? 'Etc/GMT-$h' : 'Etc/GMT+${-h}';
  }
  return 'Asia/Kolkata';
}

const _names = {
  'IST': 'Asia/Kolkata',
  'INDIA STANDARD TIME': 'Asia/Kolkata',
  'UTC': 'UTC',
  'GMT': 'UTC',
};

const _offsets = {
  330: 'Asia/Kolkata',
  345: 'Asia/Kathmandu',
  270: 'Asia/Kabul',
  210: 'Asia/Tehran',
  390: 'Asia/Yangon',
  570: 'Australia/Darwin',
  -210: 'America/St_Johns',
};
