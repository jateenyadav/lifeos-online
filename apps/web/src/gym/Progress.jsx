import { useState } from 'react';
import { Trash2 } from 'lucide-react';
import { BarChart, LineChart } from '../money/charts.jsx';
import { useGym } from './actions.js';
import { exerciseName, useExercises } from './library.js';
import {
  burnedOn,
  exerciseHistory,
  lastNDays,
  sessionsOf,
  shortDay,
  totals,
  unitLabel,
} from './data.js';
import {
  LB_PER_KG,
  addDays,
  dayKey,
  fromUnit,
  round1,
  toUnit,
  volume,
  weekStart,
} from './formulas.js';
import { CONNECT_WATCH } from './GymToday.jsx';
import { GymMeter, NumberInput, fmt } from './parts.jsx';
import { uuid } from './sync.js';
import { Card, EmptyState } from '../money/parts.jsx';
import { emptyCopy } from '../ui/looks.js';
import { useLook } from '../ui/prefs.js';

/** EmptyState with the look's words (docs/design/LOOKS.md §4). */
function LookEmpty({ title, detail }) {
  const copy = emptyCopy(useLook(), title, detail);
  return <EmptyState title={copy.title} detail={copy.detail} />;
}

const plain = (v) => fmt(v);
const one = (v) => fmt(v, 1);

/** For each entry, the average of entries in the 7 days up to it (§6: charts show the 7-day average). */
export function sevenDayAverage(entries) {
  const sorted = [...entries].sort((a, b) => a.date.localeCompare(b.date));
  return sorted.map((entry) => {
    const from = addDays(entry.date, -6);
    const span = sorted.filter((e) => e.date >= from && e.date <= entry.date);
    return {
      ...entry,
      avg: span.reduce((s, e) => s + e.weightKg, 0) / span.length,
    };
  });
}

function BodySection() {
  const { store, profile } = useGym();
  const look = useLook();
  const units = profile.units;
  const entries = sevenDayAverage(store.list('body'));
  const [values, setValues] = useState({
    date: dayKey(),
    weight: null,
    waist: null,
  });
  const [error, setError] = useState('');
  const add = (event) => {
    event.preventDefault();
    const kg = fromUnit(values.weight, units);
    if (kg == null || kg < 25 || kg > 300)
      return setError('Enter a weight between 25 and 300 kg.');
    if (values.waist != null && (values.waist < 40 || values.waist > 200))
      return setError('Waist should be between 40 and 200 cm, or empty.');
    store.put('body', uuid(), {
      date: values.date,
      weightKg: kg,
      waistCm: values.waist ?? null,
    });
    setValues({ ...values, weight: null, waist: null });
    setError('');
  };
  return (
    <details className="card gym-body">
      <summary>
        <h2>Body</h2>
        <span className="hint">Optional. Once a week is plenty.</span>
      </summary>
      <form className="inline-form" onSubmit={add}>
        <label className="field">
          <span>Date</span>
          <input
            type="date"
            value={values.date}
            max={dayKey()}
            onChange={(event) =>
              setValues({ ...values, date: event.target.value })
            }
          />
        </label>
        <label className="field">
          <span>Weight ({unitLabel(units)})</span>
          <NumberInput
            label={`Weight in ${unitLabel(units)}`}
            value={values.weight}
            onChange={(weight) => setValues({ ...values, weight })}
          />
        </label>
        <label className="field">
          <span>Waist (cm, optional)</span>
          <NumberInput
            label="Waist in cm"
            value={values.waist}
            onChange={(waist) => setValues({ ...values, waist })}
          />
        </label>
        <button type="submit" className="btn btn-quiet">
          Add
        </button>
      </form>
      {error && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      {entries.length > 0 ? (
        <>
          <LineChart
            label="Body weight, 7-day average"
            labels={entries.map((e) => shortDay(e.date))}
            series={[
              {
                name: '7-day average',
                color: 'var(--chart-2)',
                values: entries.map((e) => toUnit(e.avg, units)),
              },
            ]}
            format={(v) => `${one(v)} ${unitLabel(units)}`}
            axis={one}
            area={false}
          />
          <ul className="meal-list">
            {[...entries]
              .reverse()
              .slice(0, 10)
              .map((entry) => (
                <li key={entry.id}>
                  <span>
                    <strong>{shortDay(entry.date)}</strong>
                    <small>
                      {one(toUnit(entry.weightKg, units))} {unitLabel(units)}
                      {entry.waistCm
                        ? ` · waist ${fmt(entry.waistCm)} cm`
                        : ''}{' '}
                      · 7-day average {one(toUnit(entry.avg, units))}
                    </small>
                  </span>
                  <button
                    type="button"
                    className="icon-button"
                    aria-label={`Delete body entry for ${shortDay(entry.date)}`}
                    onClick={() => store.remove('body', entry.id)}
                  >
                    <Trash2 size={15} />
                  </button>
                </li>
              ))}
          </ul>
        </>
      ) : (
        <p className="hint">
          {look === 'classic'
            ? 'Nothing yet. Weight is optional and never required.'
            : `${emptyCopy(look, '').title} Weight is optional and never required.`}
        </p>
      )}
    </details>
  );
}

export default function Progress() {
  const { store, profile, plan } = useGym();
  const library = useExercises(store);
  const units = profile.units;
  const sessions = sessionsOf(store);
  const counts = new Map();
  for (const s of sessions)
    for (const e of s.entries ?? [])
      if (e.sets?.some((set) => set.done && !set.warmup && set.weightKg > 0))
        counts.set(e.exerciseId, (counts.get(e.exerciseId) ?? 0) + 1);
  const logged = [...counts.keys()].sort(
    (a, b) => counts.get(b) - counts.get(a),
  );
  const [picked, setPicked] = useState(null);
  const exerciseId = picked && counts.has(picked) ? picked : logged[0];
  const history = exerciseId ? exerciseHistory(store, exerciseId) : [];
  const today = dayKey();
  const thisWeek = weekStart(today);
  const weeks = Array.from({ length: 12 }, (_, i) =>
    addDays(thisWeek, (i - 11) * 7),
  );
  const weekRows = weeks.map((monday) => {
    const inWeek = sessions.filter(
      (s) => s.date >= monday && s.date <= addDays(monday, 6),
    );
    const kg = inWeek.reduce(
      (sum, s) => sum + s.entries.reduce((n, e) => n + volume(e.sets), 0),
      0,
    );
    return { monday, count: inWeek.length, kg };
  });
  const muscles = new Map();
  for (const s of sessions.filter((x) => x.date >= thisWeek))
    for (const e of s.entries ?? []) {
      const ex = library.byId.get(e.exerciseId);
      for (const m of ex?.primaryMuscles ?? [])
        muscles.set(m, (muscles.get(m) ?? 0) + volume(e.sets));
    }
  const muscleRows = [...muscles.entries()]
    .filter(([, v]) => v > 0)
    .sort((a, b) => b[1] - a[1]);
  const month = lastNDays(30, today);
  const health = month.map((d) => store.get('health', d));
  const hasSteps = health.some((h) => h?.steps != null);
  const fortnight = lastNDays(14, today);
  const eatenBurned = fortnight.map((d) => ({
    date: d,
    eaten: totals(store.list('meal').filter((m) => m.date === d)).kcal,
    burned: burnedOn(store, d, profile, plan).total,
  }));
  const toU = (kg) => (units === 'lb' ? kg * LB_PER_KG : kg);
  return (
    <div className="gym-page">
      <div className="money-grid gym-progress">
        <Card title="Strength over time" className="span-2">
          {logged.length ? (
            <>
              <label className="field gym-inline-field">
                <span>Exercise</span>
                <select
                  value={exerciseId}
                  onChange={(event) => setPicked(event.target.value)}
                >
                  {logged.map((id) => (
                    <option key={id} value={id}>
                      {exerciseName(library, id)}
                    </option>
                  ))}
                </select>
              </label>
              <LineChart
                label={`${exerciseName(library, exerciseId)}: estimated 1-rep max and best weight`}
                labels={history.map((h) => shortDay(h.date))}
                series={[
                  {
                    name: 'Estimated 1-rep max',
                    color: 'var(--chart-1)',
                    values: history.map((h) =>
                      toUnit(round1(h.e1rm ?? h.weight ?? 0), units),
                    ),
                  },
                  {
                    name: 'Best weight',
                    color: 'var(--chart-2)',
                    values: history.map((h) => toUnit(h.weight ?? 0, units)),
                    dashed: true,
                  },
                ]}
                format={(v) => `${one(v)} ${unitLabel(units)}`}
                axis={plain}
                area={false}
              />
            </>
          ) : (
            <LookEmpty
              title="No weighted sets yet"
              detail="Log a few sets with weight and your progress line starts here."
            />
          )}
        </Card>
        <Card title="This week by muscle">
          {muscleRows.length ? (
            <ol className="rank-list">
              {muscleRows.slice(0, 8).map(([muscle, kg]) => (
                <li key={muscle}>
                  <div>
                    <strong>{muscle[0].toUpperCase() + muscle.slice(1)}</strong>
                  </div>
                  <b>
                    {fmt(toU(kg))} {unitLabel(units)}
                  </b>
                  <GymMeter
                    value={kg}
                    max={muscleRows[0][1]}
                    tone="info"
                    label={`${muscle} volume`}
                  />
                </li>
              ))}
            </ol>
          ) : (
            <LookEmpty
              title="Nothing this week yet"
              detail="Volume uses each exercise's main muscles."
            />
          )}
        </Card>
        <Card title="Weekly volume" className="span-2">
          <BarChart
            label={`Weekly volume in ${unitLabel(units)}`}
            data={weekRows.map((w) => ({
              key: w.monday,
              label: shortDay(w.monday),
              value: Math.round(toU(w.kg)),
              tip: `Week of ${shortDay(w.monday)}`,
            }))}
            highlight={thisWeek}
            format={(v) => `${plain(v)} ${unitLabel(units)}`}
            axis={plain}
          />
        </Card>
        <Card title="Sessions per week">
          <BarChart
            label="Sessions per week"
            data={weekRows.map((w) => ({
              key: w.monday,
              label: shortDay(w.monday),
              value: w.count,
              tip: `Week of ${shortDay(w.monday)}`,
            }))}
            highlight={thisWeek}
            color="var(--chart-5)"
            format={(v) => `${v} session${v === 1 ? '' : 's'}`}
            axis={plain}
          />
          <p className="hint">
            Your goal: {profile.gymDaysPerWeek} days a week.
          </p>
        </Card>
        <Card title="Steps per day" className="span-2">
          {hasSteps ? (
            <BarChart
              label="Steps per day, last 30 days"
              data={month.map((d, i) => ({
                key: d,
                label: shortDay(d),
                value: health[i]?.steps ?? 0,
              }))}
              highlight={today}
              color="var(--chart-6)"
              format={(v) => `${plain(v)} steps`}
              axis={plain}
            />
          ) : (
            <LookEmpty title="No steps yet" detail={`${CONNECT_WATCH}.`} />
          )}
        </Card>
        <Card title="Eaten and burned">
          <LineChart
            label="Calories eaten and burned per day, last 14 days"
            labels={eatenBurned.map((r) => String(Number(r.date.slice(8))))}
            series={[
              {
                name: 'Eaten',
                color: 'var(--chart-1)',
                values: eatenBurned.map((r) => Math.round(r.eaten)),
              },
              ...(plan.bmr != null
                ? [
                    {
                      name: 'Burned',
                      color: 'var(--chart-4)',
                      values: eatenBurned.map((r) => Math.round(r.burned ?? 0)),
                      dashed: true,
                    },
                  ]
                : []),
            ]}
            format={(v) => `${plain(v)} kcal`}
            axis={plain}
            area={false}
          />
          {plan.bmr == null && (
            <p className="hint">
              Add your details in Settings to see calories burned.
            </p>
          )}
        </Card>
      </div>
      <BodySection />
    </div>
  );
}
