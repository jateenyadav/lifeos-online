/**
 * Payments an AI app read in e-mails or in another money app (docs/CONNECT_AI.md, "Payments from
 * your e-mail"). The same payment is often seen twice: in a bank e-mail and in the phone's bank
 * SMS. These rules decide when two of them are one payment. Nothing is ever dropped on a weak
 * match: it is saved and put on the Review list.
 */
import { addDays, daysBetween, stamp } from './dates.js';
import { normRef } from './ledger.js';

/** Marks the keys of payments that came in this way: `mail:<app>:<id>`. */
const MAIL = 'mail:';
const NEAR_MS = 3 * 3600000;
const DAY_MS = 86400000;

export const mailKey = (app, id) =>
  `${MAIL}${String(app).trim().toLowerCase()}:${String(id).trim()}`;
export const fromMail = (txn) =>
  Boolean(txn.sourceKeys?.some((key) => key.startsWith(MAIL)));

/**
 * Which saved payment `item` is: `same` (surely), `maybe` (worth a look) or `none`.
 *   - equal bank reference: the same; two different references: never the same
 *   - otherwise the same amount, direction and account, within 3 hours (or on the same day when a
 *     time is missing), and the saved one did not already stand for another e-mail
 */
export function matchPayment(item, txns) {
  let same = null;
  let sameGap = Infinity;
  let maybe = null;
  for (const txn of txns) {
    if (
      txn.deleted ||
      txn.amountMinor !== item.amountMinor ||
      txn.direction !== item.direction
    )
      continue;
    if (item.last4 && txn.last4 && item.last4.slice(-4) !== txn.last4.slice(-4))
      continue;
    if (item.utr && txn.utr) {
      if (normRef(item.utr) === normRef(txn.utr))
        return { kind: 'same', match: txn };
      continue;
    }
    const days = Math.abs(daysBetween(item.date, txn.date));
    if (days > 1) continue;
    const timed = Boolean(item.time && txn.time);
    const gap = timed
      ? Math.abs(stamp(item.date, item.time) - stamp(txn.date, txn.time))
      : days * DAY_MS;
    if (timed ? gap > NEAR_MS : days > 0) maybe ??= txn;
    // Two e-mails can be two real payments (two metro tickets), so a person decides.
    else if (fromMail(txn)) maybe = txn;
    else if (gap < sameGap) {
      same = txn;
      sameGap = gap;
    }
  }
  if (same) return { kind: 'same', match: same };
  return maybe
    ? { kind: 'maybe', match: maybe }
    : { kind: 'none', match: null };
}

/** The user put work into it (a friend's share, a claim, ...), so it is never merged away. */
export const isWorkedOn = (txn) =>
  Boolean(
    txn.peerTag ||
    txn.reimburseTag ||
    txn.reimbursedById ||
    txn.refundOfId ||
    txn.transferId ||
    txn.splits?.length,
  );

/** From which day to read e-mails again: a few days back, because banks write late. */
export const readAgainFrom = (lastDate, today) =>
  lastDate && lastDate > addDays(today, -30)
    ? addDays(lastDate, -3)
    : addDays(today, -30);
