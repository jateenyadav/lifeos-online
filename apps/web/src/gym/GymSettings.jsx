import { useState } from 'react';
import { Chips } from '../ui/Sheet.jsx';
import { useGym } from './actions.js';
import { energyPlan, fromUnit, toUnit } from './formulas.js';
import { NumberInput, fmt } from './parts.jsx';

export const goalOptions = [
  { value: 'lose', label: 'Lose slowly' },
  { value: 'maintain', label: 'Stay the same' },
  { value: 'gain', label: 'Gain' },
];
const activityOptions = [
  { value: 'low', label: 'Low (mostly sitting)' },
  { value: 'light', label: 'Light (some walking)' },
  { value: 'moderate', label: 'Moderate (on my feet a lot)' },
  { value: 'high', label: 'High (physical work)' },
];
const nudgeOptions = [
  { value: 'firm', label: 'Firm' },
  { value: 'gentle', label: 'Gentle' },
  { value: 'fun', label: 'Fun' },
];

function Why({ children }) {
  return <small className="field-hint">{children}</small>;
}

export default function GymSettings() {
  const { store, profile } = useGym();
  const [values, setValues] = useState(() => ({
    ...profile,
    weight: toUnit(profile.weightKg, profile.units),
  }));
  const [message, setMessage] = useState('');
  const [error, setError] = useState('');
  const set = (key) => (value) => {
    setMessage('');
    setValues((current) => {
      if (key === 'units')
        return {
          ...current,
          units: value,
          weight: toUnit(fromUnit(current.weight, current.units), value),
        };
      return { ...current, [key]: value };
    });
  };
  const weightKg = fromUnit(values.weight, values.units);
  const preview = energyPlan({ ...values, weightKg });
  const year = new Date().getFullYear();
  function save(event) {
    event.preventDefault();
    const problems = [];
    const inRange = (v, lo, hi) => v == null || (v >= lo && v <= hi);
    if (!inRange(values.birthYear, 1920, year - 10))
      problems.push(`Birth year should be between 1920 and ${year - 10}.`);
    if (!inRange(values.heightCm, 100, 250))
      problems.push('Height should be between 100 and 250 cm.');
    if (!inRange(weightKg, 25, 300))
      problems.push('Weight should be between 25 and 300 kg.');
    if (!inRange(values.stepGoal, 1000, 50000))
      problems.push('Step goal should be between 1,000 and 50,000.');
    if (!inRange(values.restSeconds, 15, 600))
      problems.push('Rest time should be between 15 and 600 seconds.');
    if (problems.length) {
      setError(problems.join(' '));
      return;
    }
    setError('');
    store.put('profile', 'me', {
      sex: values.sex || null,
      birthYear: values.birthYear == null ? null : Math.round(values.birthYear),
      heightCm: values.heightCm,
      weightKg,
      activity: values.activity,
      goal: values.goal,
      stepGoal: Math.round(values.stepGoal ?? 8000),
      gymDaysPerWeek: values.gymDaysPerWeek,
      units: values.units,
      restSeconds: Math.round(values.restSeconds ?? 90),
      nudge: values.nudge,
    });
    setMessage('Saved. Your targets are updated.');
  }
  return (
    <form
      className="gym-page gym-settings"
      onSubmit={save}
      aria-label="Gym settings"
    >
      <section className="card">
        <header className="card-head">
          <h2>About you</h2>
        </header>
        <p className="hint">
          Every field is optional. They only help estimate how much energy and
          protein your body needs. They stay in your account.
        </p>
        <div className="form-grid">
          <label className="field">
            <span>Body type for the formula</span>
            <select
              value={values.sex ?? ''}
              onChange={(event) => set('sex')(event.target.value || null)}
            >
              <option value="">Prefer not to say</option>
              <option value="male">Male</option>
              <option value="female">Female</option>
            </select>
            <Why>
              The energy formula differs a little between male and female
              bodies.
            </Why>
          </label>
          <label className="field">
            <span>Birth year</span>
            <NumberInput
              label="Birth year"
              step="1"
              value={values.birthYear}
              onChange={set('birthYear')}
            />
            <Why>Your body uses a bit less energy each decade.</Why>
          </label>
          <label className="field">
            <span>Height (cm)</span>
            <NumberInput
              label="Height in cm"
              value={values.heightCm}
              onChange={set('heightCm')}
            />
            <Why>Taller bodies use more energy at rest.</Why>
          </label>
          <label className="field">
            <span>Weight ({values.units})</span>
            <NumberInput
              label={`Weight in ${values.units}`}
              value={values.weight}
              onChange={set('weight')}
            />
            <Why>
              Sets your protein target and calorie estimates. Never shown on
              Today.
            </Why>
          </label>
          <label className="field">
            <span>How active is your day?</span>
            <select
              value={values.activity}
              onChange={(event) => set('activity')(event.target.value)}
            >
              {activityOptions.map((o) => (
                <option key={o.value} value={o.value}>
                  {o.label}
                </option>
              ))}
            </select>
            <Why>Outside the gym. Walking and work count here.</Why>
          </label>
        </div>
        <fieldset className="gym-fieldset">
          <legend>Goal</legend>
          <Chips
            options={goalOptions}
            value={values.goal}
            onChange={set('goal')}
            label="Choose a goal"
          />
          <Why>
            “Lose slowly” never goes below a safe floor. Food here is about
            eating enough and getting protein.
          </Why>
        </fieldset>
        <dl className="mini-stats" aria-label="Your estimates">
          <div>
            <dt>Body at rest</dt>
            <dd>{preview.bmr != null ? `${fmt(preview.bmr)} kcal` : '—'}</dd>
          </div>
          <div>
            <dt>Daily energy</dt>
            <dd>{preview.tdee != null ? `${fmt(preview.tdee)} kcal` : '—'}</dd>
          </div>
          <div>
            <dt>Food target</dt>
            <dd data-testid="settings-target">
              {preview.target != null ? `${fmt(preview.target)} kcal` : '—'}
            </dd>
          </div>
          <div>
            <dt>Protein</dt>
            <dd>
              {preview.protein != null
                ? `${fmt(preview.protein)} g (${fmt(preview.proteinRange[0])} to ${fmt(preview.proteinRange[1])})`
                : '—'}
            </dd>
          </div>
        </dl>
      </section>
      <section className="card">
        <header className="card-head">
          <h2>Goals and style</h2>
        </header>
        <div className="form-grid">
          <label className="field">
            <span>Daily step goal</span>
            <NumberInput
              label="Daily step goal"
              step="500"
              value={values.stepGoal}
              onChange={set('stepGoal')}
            />
            <Why>Fills the steps ring and the green dot on the calendar.</Why>
          </label>
          <label className="field">
            <span>Gym days per week</span>
            <select
              value={values.gymDaysPerWeek}
              onChange={(event) =>
                set('gymDaysPerWeek')(Number(event.target.value))
              }
            >
              {[1, 2, 3, 4, 5, 6, 7].map((n) => (
                <option key={n} value={n}>
                  {n}
                </option>
              ))}
            </select>
            <Why>A week with this many gym days keeps your streak going.</Why>
          </label>
          <label className="field">
            <span>Rest between sets (seconds)</span>
            <NumberInput
              label="Rest between sets in seconds"
              step="15"
              value={values.restSeconds}
              onChange={set('restSeconds')}
            />
            <Why>Used by the rest timer in the phone app.</Why>
          </label>
        </div>
        <fieldset className="gym-fieldset">
          <legend>Units</legend>
          <Chips
            options={[
              { value: 'kg', label: 'Kilograms (kg)' },
              { value: 'lb', label: 'Pounds (lb)' },
            ]}
            value={values.units}
            onChange={set('units')}
            label="Choose units"
          />
        </fieldset>
        <fieldset className="gym-fieldset">
          <legend>Nudge tone</legend>
          <Chips
            options={nudgeOptions}
            value={values.nudge}
            onChange={set('nudge')}
            label="Choose a nudge tone"
          />
          <Why>How the one-line nudge on Gym Today talks to you.</Why>
        </fieldset>
      </section>
      {error && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      {message && (
        <p className="workspace-notice" role="status">
          {message}
        </p>
      )}
      <div className="row-actions">
        <button type="submit" className="btn btn-primary">
          Save settings
        </button>
      </div>
    </form>
  );
}
