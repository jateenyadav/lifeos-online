import { useEffect, useRef, useState } from 'react';
import {
  Check,
  Dumbbell,
  Flame,
  Footprints,
  NotebookPen,
  Utensils,
  Zap,
} from 'lucide-react';
import { useGym } from './actions.js';
import {
  burnedOn,
  dayInfo,
  dayRecord,
  gymDaySet,
  longDay,
  lowIntakeLine,
  nudgeLine,
  overTargetLine,
  totals,
} from './data.js';
import { dayKey, weekStreak } from './formulas.js';
import { GymMeter, GymRing, fmt } from './parts.jsx';
import { celebrate } from '../ui/celebrate.js';
import { lookWord } from '../ui/looks.js';
import { useLook } from '../ui/prefs.js';

export const CONNECT_WATCH = 'Connect your watch in the LifeOS phone app';

/** The day note: typed freely, saved when the box loses focus. */
export function DayNote({ store, date }) {
  const saved = dayRecord(store, date).note;
  const [draft, setDraft] = useState(null);
  const save = () => {
    if (draft !== null && draft !== saved)
      store.put('day', date, {
        ...dayRecord(store, date),
        note: draft.slice(0, 2000),
      });
    setDraft(null);
  };
  return (
    <label className="field gym-note">
      <span>Note for the day</span>
      <textarea
        rows={3}
        maxLength={2000}
        placeholder="How did it feel? Anything to remember?"
        value={draft ?? saved}
        onChange={(event) => setDraft(event.target.value)}
        onBlur={save}
      />
    </label>
  );
}

export function GymTick({ store, date, info }) {
  const look = useLook();
  const toggle = (event) => {
    const on = !info.day?.gym;
    store.put('day', date, { ...dayRecord(store, date), gym: on });
    if (on) celebrate(event.currentTarget, lookWord(look, 'cheer'));
  };
  const fromSession = info.sessions.length > 0;
  return (
    <button
      type="button"
      className={`gym-tick ${info.gym ? 'is-on' : ''}`}
      aria-pressed={info.gym}
      disabled={fromSession}
      title={fromSession ? 'Ticked by your session' : undefined}
      onClick={toggle}
    >
      <span className="gym-tick-box" aria-hidden="true">
        {info.gym && <Check size={16} />}
      </span>
      <span>
        <strong>{info.gym ? 'Gym done today' : 'Mark gym done today'}</strong>
        <small>
          {fromSession
            ? `${info.sessions.length} session${info.sessions.length === 1 ? '' : 's'} logged`
            : 'Trained somewhere else? Tick it here.'}
        </small>
      </span>
    </button>
  );
}

const STEPS_PARTY = 'lifeos.stepsParty';
/** Fires the step-goal celebration once per day, the first time the goal shows as met. */
function useStepsParty(ref, met, today, word) {
  useEffect(() => {
    if (!met || !word || !ref.current) return;
    try {
      if (window.localStorage.getItem(STEPS_PARTY) === today) return;
      window.localStorage.setItem(STEPS_PARTY, today);
    } catch {
      return;
    }
    const timer = setTimeout(() => celebrate(ref.current, word), 900);
    return () => clearTimeout(timer);
  }, [ref, met, today, word]);
}

export default function GymToday({ onQuick }) {
  const { store, profile, plan } = useGym();
  const look = useLook();
  const loud = look !== 'classic';
  const w = (key, fallback) => lookWord(look, key, fallback);
  const ringRef = useRef(null);
  const today = dayKey();
  const info = dayInfo(store, today, profile);
  const eaten = totals(info.meals);
  const burned = burnedOn(store, today, profile, plan);
  const steps = info.health?.steps ?? null;
  const hour = new Date().getHours();
  const calm = lowIntakeLine({
    date: today,
    today,
    hour,
    eaten: eaten.kcal,
    mealCount: info.meals.length,
    bmr: plan.bmr,
  });
  const over = overTargetLine(eaten.kcal, plan.target);
  const streak = loud
    ? weekStreak(gymDaySet(store), profile.gymDaysPerWeek, today)
    : 0;
  useStepsParty(
    ringRef,
    loud && steps != null && steps >= profile.stepGoal,
    today,
    w('stepsGoal'),
  );
  return (
    <div className="gym-page">
      <section className="card hero-card gym-hero" aria-label="Gym today">
        <div className="gym-hero-text">
          <span className="label">{longDay(today)}</span>
          {loud && <p className="gym-go">{info.gym ? w('goDone') : w('go')}</p>}
          <p className="gym-nudge">
            {nudgeLine(profile.nudge, info.gym, today)}
          </p>
          <div className="row-actions wrap">
            <button type="button" className="btn btn-primary" onClick={onQuick}>
              <Zap size={17} aria-hidden="true" /> Quick session (10 min)
            </button>
            <a className="btn btn-quiet" href="#gym/workout">
              <Dumbbell size={17} aria-hidden="true" /> Full workout
            </a>
          </div>
        </div>
        <GymTick store={store} date={today} info={info} />
      </section>

      <div className="gym-grid">
        <section className="card gym-stat" aria-label="Steps today">
          <header className="card-head">
            <h2>
              <Footprints size={16} aria-hidden="true" /> {w('steps', 'Steps')}
            </h2>
          </header>
          {loud && (
            <p className="gym-streak" data-testid="look-streak">
              <strong>{w('streakShort')(streak)}</strong>
              <span>{w('streakLine')}</span>
            </p>
          )}
          {steps == null ? (
            <p className="gym-empty-line">
              {CONNECT_WATCH}. Your steps and heart rate show up here after the
              phone syncs.
            </p>
          ) : (
            <div className="gym-stat-row" ref={ringRef}>
              <GymRing
                value={steps}
                max={profile.stepGoal}
                size={104}
                label={`${fmt(steps)} of ${fmt(profile.stepGoal)} steps`}
              >
                <strong>
                  {Math.min(999, Math.round((steps / profile.stepGoal) * 100))}%
                </strong>
              </GymRing>
              <div>
                <strong className="mid-number">{fmt(steps)}</strong>
                <small className="hint">of {fmt(profile.stepGoal)} steps</small>
              </div>
            </div>
          )}
        </section>

        <section className="card gym-stat" aria-label="Food today">
          <header className="card-head">
            <h2>
              <Utensils size={16} aria-hidden="true" /> {w('food', 'Food')}
            </h2>
            <a className="link-button" href="#gym/food">
              Log food
            </a>
          </header>
          <div className="gym-stat-row">
            {plan.target != null ? (
              <GymRing
                value={eaten.kcal}
                max={plan.target}
                size={104}
                label={`${fmt(eaten.kcal)} of ${fmt(plan.target)} kcal eaten`}
              >
                <strong>{fmt(eaten.kcal)}</strong>
                <small>kcal</small>
              </GymRing>
            ) : null}
            <div className="gym-stack">
              <span>
                <strong className="mid-number" data-testid="eaten">
                  {fmt(eaten.kcal)} kcal
                </strong>
                <small className="hint">
                  {plan.target != null
                    ? `eaten of about ${fmt(plan.target)}`
                    : 'eaten. Add your details in Settings to see a target.'}
                </small>
              </span>
              <span className="gym-protein">
                <small>
                  Protein {fmt(eaten.proteinG)} g
                  {plan.protein ? ` of ${fmt(plan.protein)} g` : ''}
                </small>
                {plan.protein ? (
                  <GymMeter
                    value={eaten.proteinG}
                    max={plan.protein}
                    tone="info"
                    label="Protein eaten today"
                  />
                ) : null}
              </span>
            </div>
          </div>
          {over && <p className="gym-calm">{over}</p>}
          {calm && <p className="gym-calm">{calm}</p>}
        </section>

        <section className="card gym-stat" aria-label="Calories burned today">
          <header className="card-head">
            <h2>
              <Flame size={16} aria-hidden="true" /> Calories burned
            </h2>
          </header>
          {burned.total != null ? (
            <>
              <strong className="mid-number" data-testid="burned">
                {fmt(burned.total)} kcal
              </strong>
              <small className="hint">
                Body at rest {fmt(plan.bmr)} + moving {fmt(burned.active)}
                {info.health?.activeKcal != null
                  ? ' (from your watch)'
                  : ' (estimate)'}
              </small>
            </>
          ) : (
            <p className="gym-empty-line">
              Add height, weight and birth year in{' '}
              <a href="#gym/settings">Settings</a> to estimate this.
            </p>
          )}
        </section>

        <section className="card gym-stat" aria-label="Note for the day">
          <header className="card-head">
            <h2>
              <NotebookPen size={16} aria-hidden="true" /> Today
            </h2>
          </header>
          <DayNote key={today} store={store} date={today} />
        </section>
      </div>
    </div>
  );
}
