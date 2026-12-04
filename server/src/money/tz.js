/**
 * Instant (epoch ms) ⇄ local calendar day + time in an IANA time zone, without a library.
 * The phone stores instants; the server rows use local `YYYY-MM-DD` + `HH:mm` (docs/MONEY_SYNC.md).
 */

export const DEFAULT_TZ = 'Asia/Kolkata';
const DAY = 86400000;
const formatters = new Map();
const dayOffsets = new Map();

export function validTimeZone(tz) {
  if (typeof tz !== 'string' || !tz || tz.length > 64) return false;
  try {
    new Intl.DateTimeFormat('en-US', { timeZone: tz });
    return true;
  } catch {
    return false;
  }
}

function formatter(tz) {
  let value = formatters.get(tz);
  if (!value) {
    value = new Intl.DateTimeFormat('en-US', {
      timeZone: tz,
      hourCycle: 'h23',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit',
    });
    formatters.set(tz, value);
  }
  return value;
}

/** Local wall clock minus UTC, in ms, at instant `ms`. */
function exactOffset(ms, tz) {
  const parts = {};
  for (const part of formatter(tz).formatToParts(new Date(ms)))
    parts[part.type] = part.value;
  const wall = Date.UTC(
    Number(parts.year),
    Number(parts.month) - 1,
    Number(parts.day),
    Number(parts.hour) % 24,
    Number(parts.minute),
    Number(parts.second),
  );
  return wall - (ms - (((ms % 1000) + 1000) % 1000));
}

/** Offsets only change a few times a year: cache one per UTC day when start and end agree. */
export function offsetAt(ms, tz) {
  const day = Math.floor(ms / DAY);
  const key = `${tz}\u0000${day}`;
  let cached = dayOffsets.get(key);
  if (cached === undefined) {
    const start = exactOffset(day * DAY, tz);
    const end = exactOffset(day * DAY + DAY - 1, tz);
    cached = start === end ? start : null;
    if (dayOffsets.size > 50000) dayOffsets.clear();
    dayOffsets.set(key, cached);
  }
  return cached ?? exactOffset(ms, tz);
}

const pad = (value) => String(value).padStart(2, '0');

/** Instant → `{ date: 'YYYY-MM-DD', time: 'HH:mm', msOfDay }` in `tz`. */
export function localParts(ms, tz = DEFAULT_TZ) {
  const wall = ms + offsetAt(ms, tz);
  const date = new Date(wall).toISOString().slice(0, 10);
  const msOfDay = ((wall % DAY) + DAY) % DAY;
  const minutes = Math.floor(msOfDay / 60000);
  return {
    date,
    time: `${pad(Math.floor(minutes / 60))}:${pad(minutes % 60)}`,
    msOfDay,
  };
}

export const localDay = (ms, tz) => localParts(ms, tz).date;

/** Local day + ms since local midnight → instant. DST gaps move forward, like Dart's DateTime. */
export function localToMs(date, msOfDay, tz = DEFAULT_TZ) {
  const wall = Date.parse(`${date}T00:00:00Z`) + msOfDay;
  let guess = wall - offsetAt(wall, tz);
  const second = wall - offsetAt(guess, tz);
  if (second !== guess) guess = second;
  return guess;
}

/** `HH:mm` → ms since midnight. */
export const timeMs = (time) => {
  const [hours, minutes] = time.split(':').map(Number);
  return (hours * 60 + minutes) * 60000;
};

/** Local midnight of a day (how the phone stores a date-only value). */
export const dayStartMs = (date, tz) => localToMs(date, 0, tz);
