import { createContext, useContext } from 'react';
import { dayKey, round1 } from './formulas.js';
import { emptySet, sessionKcal } from './data.js';
import { uuid } from './sync.js';

/** { store, snap, profile, plan, user } for every Gym screen. */
export const GymContext = createContext(null);
export const useGym = () => useContext(GymContext);

/** The short body-weight list for the 10-minute Quick session (§7.3). */
export const quickList = [
  { exerciseId: 'Bodyweight_Squat', reps: 15 },
  { exerciseId: 'Pushups', reps: 10 },
  { exerciseId: 'Plank', reps: null, durationSec: 45 },
];

export function newSession(values = {}) {
  return {
    date: dayKey(),
    title: 'Workout',
    type: 'Strength',
    startedAt: new Date().toISOString(),
    endedAt: null,
    quick: false,
    note: '',
    entries: [],
    avgHr: null,
    maxHr: null,
    kcal: null,
    kcalSource: null,
    ...values,
  };
}

export function startSession(store, values) {
  const id = uuid();
  store.put('session', id, newSession(values));
  return id;
}

export const startQuickSession = (store) =>
  startSession(store, {
    title: 'Quick session',
    quick: true,
    entries: quickList.map((item) => ({
      exerciseId: item.exerciseId,
      note: '',
      sets: [0, 1].map(() =>
        emptySet({ reps: item.reps, durationSec: item.durationSec ?? null }),
      ),
    })),
  });

export const startFromTemplate = (store, template) =>
  startSession(store, {
    title: template.name.slice(0, 80),
    entries: (template.items ?? []).map((item) => ({
      exerciseId: item.exerciseId,
      note: '',
      sets: Array.from({ length: item.sets || 1 }, () =>
        emptySet({ reps: item.reps ?? null, weightKg: item.weightKg ?? null }),
      ),
    })),
  });

/** Ends a session and stores its calories (rounded, §5.9) unless the watch or the user gave them. */
export function finishSession(store, session, profile) {
  const ended = { ...session, endedAt: new Date().toISOString() };
  if (session.kcalSource !== 'watch' && session.kcalSource !== 'manual') {
    const { kcal, source } = sessionKcal(
      { ...ended, kcal: null, kcalSource: null },
      profile,
    );
    ended.kcal = kcal == null ? null : Math.min(5000, Math.round(kcal));
    ended.kcalSource = kcal == null ? null : source;
  }
  store.put('session', session.id, ended);
}

export function templateFrom(session, name) {
  return {
    name: name.slice(0, 60),
    items: session.entries.slice(0, 30).map((entry) => {
      const work = entry.sets.filter((s) => !s.warmup);
      const top = work.at(-1) ?? entry.sets.at(-1);
      return {
        exerciseId: entry.exerciseId,
        sets: Math.min(10, Math.max(1, work.length || entry.sets.length || 1)),
        reps: top?.reps ? Math.min(100, Math.max(1, top.reps)) : null,
        weightKg: top?.weightKg != null ? round1(top.weightKg) : null,
      };
    }),
  };
}
