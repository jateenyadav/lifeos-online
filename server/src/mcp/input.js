/** Shared fields, limits and words for the AI tools (docs/CONNECT_AI.md). */
import { z } from 'zod';
import { addDays } from '../money/dates.js';

export const dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
export const weekdayOf = (date) => new Date(`${date}T12:00:00Z`).getUTCDay();
export const longWeekday = (date) =>
  new Date(`${date}T12:00:00Z`).toLocaleDateString('en-IN', {
    weekday: 'long',
    timeZone: 'UTC',
  });

const realDate = (value) => {
  const parsed = new Date(`${value}T12:00:00Z`);
  return (
    !Number.isNaN(parsed.getTime()) &&
    parsed.toISOString().slice(0, 10) === value
  );
};
export const date = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Use a date like 2026-12-24.')
  .refine(realDate, 'This date does not exist.');
export const time = z
  .string()
  .regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Use a 24-hour time like 18:30.');
export const entryId = z
  .string()
  .regex(/^[a-f\d]{24}$/i, 'Use the id from a LifeOS list or search.');
export const title = z
  .string()
  .trim()
  .min(1, 'Send a title.')
  .max(120, 'Keep the title within 120 characters.');
export const amount = z
  .number()
  .min(0.01, 'Send an amount greater than zero.')
  .max(99999999.99, 'This amount is too large.')
  .describe('Amount in rupees, for example 250 or 99.5.');
export const limit = (most, usual) =>
  z.number().int().min(1).max(most).default(usual);

/** From/to with a usual range, refused when they are the wrong way round. */
export function range({ from, to }, { today, days }) {
  const end = to ?? (from && from > today ? from : today);
  const start = from ?? addDays(end, 1 - days);
  if (start > end) throw new ToolError('"from" must not be after "to".');
  return { from: start, to: end };
}

export const toMinor = (rupees) => Math.round(rupees * 100);
export const toRupees = (minor) => minor / 100;
export const inr = (minor) =>
  `₹${(minor / 100).toLocaleString('en-IN', { maximumFractionDigits: 2 })}`;

/** A problem the AI can explain or fix itself. The words are safe to show. */
export class ToolError extends Error {}

/** Cuts long text, and says so. */
export const cut = (text, most) =>
  text.length > most
    ? { text: `${text.slice(0, most)}…`, textCut: true }
    : { text };

/** Leaves out empty fields, so answers stay short. */
export const compact = (row) =>
  Object.fromEntries(
    Object.entries(row).filter(
      ([, value]) =>
        value !== null &&
        value !== undefined &&
        value !== '' &&
        value !== false,
    ),
  );

/** Every word of the search must appear somewhere in the text. */
export function matches(query, ...parts) {
  const text = parts.join(' ').toLowerCase();
  return String(query ?? '')
    .toLowerCase()
    .split(/\s+/)
    .filter(Boolean)
    .every((word) => text.includes(word));
}

/** { field: { from, to } } for the fields that really changed. */
export const changesOf = (before, after, names) =>
  Object.fromEntries(
    Object.entries(names)
      .filter(
        ([field]) =>
          JSON.stringify(before[field] ?? null) !==
          JSON.stringify(after[field] ?? null),
      )
      .map(([field, name]) => [
        name,
        { from: before[field] ?? null, to: after[field] ?? null },
      ]),
  );
