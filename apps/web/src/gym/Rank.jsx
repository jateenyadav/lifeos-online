import { useEffect, useRef } from 'react';
import CountUp from '../ui/CountUp.jsx';
import { showLevelUp } from '../ui/celebrate.js';
import { gymDayNumber, xpOf } from './xp.js';

/** XP, level and "DAY N" from the gym records (docs/design/LOOKS.md §3). Cheap: plain loops. */
export const rankOf = (store, profile, user) => ({
  ...xpOf(store, profile),
  day: gymDayNumber(store, user),
});

/** Level Up: "LEVEL UP! LVL N" when a change raises the level (not on first load). */
export function useLevelUpBanner(level, ready = true) {
  const previous = useRef(null);
  useEffect(() => {
    if (!ready) {
      previous.current = null;
      return;
    }
    if (previous.current != null && level > previous.current)
      showLevelUp(level);
    previous.current = level;
  }, [level, ready]);
}

/** A stepped, segmented XP bar (Level Up) or a slim lime bar (Beast Mode). */
export function XpBar({ into, need }) {
  const share = need > 0 ? Math.min(1, into / need) : 0;
  return (
    <span
      className="xp-bar"
      role="meter"
      aria-label="XP to the next level"
      aria-valuemin={0}
      aria-valuemax={need}
      aria-valuenow={into}
      aria-valuetext={`${into} of ${need} XP`}
    >
      <i style={{ width: `${share * 100}%` }} />
    </span>
  );
}

/**
 * The page header in the loud looks. Beast Mode: "DAY N" and a compact rank line.
 * Level Up: "LVL N TITLE" with the XP bar under it. `label` names the page for screen readers.
 */
export function RankHeader({ look, rank, label }) {
  if (look === 'arcade')
    return (
      <div className="rank rank-arcade">
        <h1>
          <span className="sr-only">{label}: </span>
          LVL <CountUp value={rank.level} /> {rank.title.toUpperCase()}
        </h1>
        <span className="rank-xp" aria-hidden="true">
          XP {rank.into} / {rank.need}
        </span>
        <XpBar into={rank.into} need={rank.need} />
      </div>
    );
  return (
    <div className="rank rank-beast">
      <h1>
        <span className="sr-only">{label}: </span>
        DAY{' '}
        <b>
          <CountUp value={rank.day} />
        </b>
      </h1>
      <p className="rank-line">
        <span>LVL {rank.level}</span>
        <span>{rank.title.toUpperCase()}</span>
        <span>
          {rank.into} / {rank.need} XP
        </span>
      </p>
    </div>
  );
}
