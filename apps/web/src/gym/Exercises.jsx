import { useMemo, useState } from 'react';
import { Pencil, Plus, Search, Trash2 } from 'lucide-react';
import { Chips, Sheet } from '../ui/Sheet.jsx';
import { useGym } from './actions.js';
import { useExercises } from './library.js';
import { exerciseHistory, shortDay } from './data.js';
import { round1, toUnit } from './formulas.js';
import { ExerciseImage, fmt } from './parts.jsx';
import { uuid } from './sync.js';

export const categories = [
  'strength',
  'stretching',
  'plyometrics',
  'strongman',
  'powerlifting',
  'cardio',
  'olympic weightlifting',
];
const cap = (text) => (text ? text[0].toUpperCase() + text.slice(1) : '');

function filterList(list, { text, muscle, equipment, category }) {
  const term = text.trim().toLowerCase();
  return list.filter(
    (e) =>
      (!term || e.name.toLowerCase().includes(term)) &&
      (!muscle ||
        e.primaryMuscles.includes(muscle) ||
        e.secondaryMuscles.includes(muscle)) &&
      (!equipment || (e.equipment ?? 'none') === equipment) &&
      (!category || e.category === category),
  );
}

function FilterBar({ library, filters, setFilters }) {
  const options = useMemo(() => {
    const muscles = new Set();
    const equipment = new Set();
    for (const e of library.list) {
      e.primaryMuscles.forEach((m) => muscles.add(m));
      equipment.add(e.equipment ?? 'none');
    }
    return { muscles: [...muscles].sort(), equipment: [...equipment].sort() };
  }, [library.list]);
  const set = (key) => (event) =>
    setFilters({ ...filters, [key]: event.target.value });
  return (
    <div className="gym-filters" role="search">
      <label className="search-box">
        <Search size={16} aria-hidden="true" />
        <span className="sr-only">Search exercises</span>
        <input
          type="search"
          placeholder="Search exercises…"
          value={filters.text}
          onChange={set('text')}
        />
      </label>
      <label className="field">
        <span>Muscle</span>
        <select value={filters.muscle} onChange={set('muscle')}>
          <option value="">Any muscle</option>
          {options.muscles.map((m) => (
            <option key={m} value={m}>
              {cap(m)}
            </option>
          ))}
        </select>
      </label>
      <label className="field">
        <span>Equipment</span>
        <select value={filters.equipment} onChange={set('equipment')}>
          <option value="">Any equipment</option>
          {options.equipment.map((m) => (
            <option key={m} value={m}>
              {cap(m)}
            </option>
          ))}
        </select>
      </label>
      <label className="field">
        <span>Type</span>
        <select value={filters.category} onChange={set('category')}>
          <option value="">Any type</option>
          {categories.map((m) => (
            <option key={m} value={m}>
              {cap(m)}
            </option>
          ))}
        </select>
      </label>
    </div>
  );
}

const noFilters = { text: '', muscle: '', equipment: '', category: '' };

/** A sheet to pick one exercise (used by Workout). */
export function ExercisePicker({ onPick, onClose }) {
  const { store } = useGym();
  const library = useExercises(store);
  const [filters, setFilters] = useState(noFilters);
  const [limit, setLimit] = useState(30);
  const shown = filterList(library.list, filters);
  return (
    <Sheet title="Add an exercise" onClose={onClose} wide>
      <FilterBar library={library} filters={filters} setFilters={setFilters} />
      {library.error && <p className="hint">{library.error}</p>}
      {library.loading && <p className="hint">Loading exercises…</p>}
      <ul className="ex-pick-list">
        {shown.slice(0, limit).map((exercise) => (
          <li key={exercise.id}>
            <button type="button" onClick={() => onPick(exercise)}>
              <ExerciseImage
                exercise={exercise}
                imageBase={library.imageBase}
                size="thumb"
              />
              <span>
                <strong>{exercise.name}</strong>
                <small>
                  {cap(exercise.primaryMuscles[0] ?? exercise.category)}
                  {exercise.equipment ? ` · ${exercise.equipment}` : ''}
                  {exercise.custom ? ' · Mine' : ''}
                </small>
              </span>
            </button>
          </li>
        ))}
      </ul>
      {shown.length > limit && (
        <button
          type="button"
          className="btn btn-quiet"
          onClick={() => setLimit(limit + 30)}
        >
          Show more ({shown.length - limit} left)
        </button>
      )}
    </Sheet>
  );
}

export function ExerciseDetail({ exercise, imageBase, onClose, onEdit }) {
  const { store, profile } = useGym();
  const history = exerciseHistory(store, exercise.id);
  const best = Math.max(0, ...history.map((h) => h.e1rm ?? 0));
  const unit = profile.units;
  return (
    <Sheet title={exercise.name} onClose={onClose} wide>
      <div className="ex-detail">
        {exercise.images.length > 0 && (
          <div className="ex-detail-pics">
            {exercise.images.slice(0, 2).map((path, index) => (
              <img
                key={path}
                src={imageBase + path}
                alt={`${exercise.name}, ${index ? 'end' : 'start'} position`}
                loading="lazy"
              />
            ))}
          </div>
        )}
        <div className="pill-row">
          <span className="badge">{cap(exercise.category)}</span>
          {exercise.equipment && (
            <span className="badge badge-info">{cap(exercise.equipment)}</span>
          )}
          {exercise.level && (
            <span className="badge badge-quiet">{cap(exercise.level)}</span>
          )}
          {exercise.custom && <span className="badge badge-teal">Mine</span>}
        </div>
        <dl className="mini-stats">
          <div>
            <dt>Main muscles</dt>
            <dd>{exercise.primaryMuscles.map(cap).join(', ') || '—'}</dd>
          </div>
          <div>
            <dt>Also works</dt>
            <dd>{exercise.secondaryMuscles.map(cap).join(', ') || '—'}</dd>
          </div>
        </dl>
        {exercise.instructions.length > 0 && (
          <section>
            <h3 className="section-title">How to do it</h3>
            <ol className="ex-steps">
              {exercise.instructions.map((step, index) => (
                <li key={index}>{step}</li>
              ))}
            </ol>
          </section>
        )}
        {exercise.notes && <p className="hint">{exercise.notes}</p>}
        <section aria-label="Your history">
          <h3 className="section-title">Your history</h3>
          {history.length ? (
            <>
              <p>
                Best estimated 1-rep max:{' '}
                <strong>
                  {best ? `${fmt(toUnit(best, unit), 1)} ${unit}` : '—'}
                </strong>
              </p>
              <ul className="ex-history">
                {history
                  .slice(-6)
                  .reverse()
                  .map((row) => (
                    <li key={row.sessionId}>
                      <span>{shortDay(row.date)}</span>
                      <span>{row.sets} sets</span>
                      <span>
                        {row.weight
                          ? `top ${fmt(toUnit(row.weight, unit), 1)} ${unit}`
                          : 'body weight'}
                      </span>
                      <b>
                        {row.e1rm
                          ? `e1RM ${fmt(toUnit(round1(row.e1rm), unit), 1)}`
                          : ''}
                      </b>
                    </li>
                  ))}
              </ul>
            </>
          ) : (
            <p className="hint">You have not logged this one yet.</p>
          )}
        </section>
        {exercise.custom && (
          <div className="row-actions">
            <button type="button" className="btn btn-quiet" onClick={onEdit}>
              <Pencil size={15} aria-hidden="true" /> Edit
            </button>
            <button
              type="button"
              className="btn btn-danger-quiet"
              onClick={() => {
                if (window.confirm(`Delete “${exercise.name}”?`)) {
                  store.remove('exercise', exercise.id);
                  onClose();
                }
              }}
            >
              <Trash2 size={15} aria-hidden="true" /> Delete
            </button>
          </div>
        )}
      </div>
    </Sheet>
  );
}

const muscleOptions = [
  'abdominals',
  'abductors',
  'adductors',
  'biceps',
  'calves',
  'chest',
  'forearms',
  'glutes',
  'hamstrings',
  'lats',
  'lower back',
  'middle back',
  'neck',
  'quadriceps',
  'shoulders',
  'traps',
  'triceps',
].map((value) => ({ value, label: cap(value) }));
const equipmentOptions = [
  'body only',
  'barbell',
  'dumbbell',
  'kettlebells',
  'cable',
  'machine',
  'bands',
  'medicine ball',
  'exercise ball',
  'e-z curl bar',
  'foam roll',
  'other',
];

export function ExerciseForm({ exercise, onClose }) {
  const { store } = useGym();
  const [values, setValues] = useState({
    name: exercise?.name ?? '',
    category: exercise?.category ?? 'strength',
    equipment: exercise?.equipment ?? '',
    primaryMuscles: exercise?.primaryMuscles ?? [],
    secondaryMuscles: exercise?.secondaryMuscles ?? [],
    instructions: (exercise?.instructions ?? []).join('\n'),
    notes: exercise?.notes ?? '',
  });
  const [error, setError] = useState('');
  const set = (key) => (value) => setValues({ ...values, [key]: value });
  function save(event) {
    event.preventDefault();
    const name = values.name.trim();
    if (!name) return setError('Give the exercise a name.');
    if (values.primaryMuscles.length > 6 || values.secondaryMuscles.length > 6)
      return setError('Pick at most 6 muscles in each list.');
    store.put('exercise', exercise?.id ?? uuid(), {
      name: name.slice(0, 80),
      category: values.category,
      equipment: values.equipment || null,
      primaryMuscles: values.primaryMuscles,
      secondaryMuscles: values.secondaryMuscles,
      instructions: values.instructions
        .split('\n')
        .map((line) => line.trim().slice(0, 300))
        .filter(Boolean)
        .slice(0, 20),
      notes: values.notes.slice(0, 1000),
    });
    onClose();
  }
  return (
    <Sheet
      title={exercise ? 'Edit exercise' : 'Create exercise'}
      onClose={onClose}
    >
      <form className="form" onSubmit={save}>
        <label className="field">
          <span>Name</span>
          <input
            value={values.name}
            maxLength={80}
            onChange={(event) => set('name')(event.target.value)}
          />
        </label>
        <div className="form-grid">
          <label className="field">
            <span>Type</span>
            <select
              value={values.category}
              onChange={(event) => set('category')(event.target.value)}
            >
              {categories.map((c) => (
                <option key={c} value={c}>
                  {cap(c)}
                </option>
              ))}
            </select>
          </label>
          <label className="field">
            <span>Equipment</span>
            <select
              value={values.equipment}
              onChange={(event) => set('equipment')(event.target.value)}
            >
              <option value="">None</option>
              {equipmentOptions.map((c) => (
                <option key={c} value={c}>
                  {cap(c)}
                </option>
              ))}
            </select>
          </label>
        </div>
        <fieldset className="gym-fieldset">
          <legend>Main muscles</legend>
          <Chips
            options={muscleOptions}
            value={values.primaryMuscles}
            onChange={set('primaryMuscles')}
            label="Choose main muscles"
            multiple
            size="sm"
          />
        </fieldset>
        <fieldset className="gym-fieldset">
          <legend>Also works</legend>
          <Chips
            options={muscleOptions}
            value={values.secondaryMuscles}
            onChange={set('secondaryMuscles')}
            label="Choose other muscles"
            multiple
            size="sm"
          />
        </fieldset>
        <label className="field">
          <span>Steps (one per line)</span>
          <textarea
            rows={4}
            value={values.instructions}
            onChange={(event) => set('instructions')(event.target.value)}
          />
        </label>
        <label className="field">
          <span>Notes</span>
          <textarea
            rows={2}
            maxLength={1000}
            value={values.notes}
            onChange={(event) => set('notes')(event.target.value)}
          />
        </label>
        {error && (
          <p className="field-error" role="alert">
            {error}
          </p>
        )}
        <div className="row-actions">
          <button type="button" className="btn btn-quiet" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn-primary">
            Save exercise
          </button>
        </div>
      </form>
    </Sheet>
  );
}

export default function Exercises({ params }) {
  const { store } = useGym();
  const library = useExercises(store);
  const [filters, setFilters] = useState(() => ({
    ...noFilters,
    text: params?.get('q') ?? '',
  }));
  const [limit, setLimit] = useState(48);
  const [openId, setOpenId] = useState(null);
  const [editing, setEditing] = useState(null); // null | 'new' | exercise
  const shown = filterList(library.list, filters);
  const open = openId ? library.byId.get(openId) : null;
  return (
    <div className="gym-page">
      <div className="toolbar">
        <p className="hint">
          {library.loading
            ? 'Loading the exercise library…'
            : `${shown.length} exercises. Pictures from free-exercise-db (public domain).`}
        </p>
        <button
          type="button"
          className="btn btn-primary"
          onClick={() => setEditing('new')}
        >
          <Plus size={16} aria-hidden="true" /> Create exercise
        </button>
      </div>
      <FilterBar
        library={library}
        filters={filters}
        setFilters={(next) => {
          setFilters(next);
          setLimit(48);
        }}
      />
      {library.error && (
        <div className="notice notice-warn" role="alert">
          <span>{library.error}</span>
          <button
            type="button"
            className="btn btn-quiet btn-sm"
            onClick={library.retry}
          >
            Try again
          </button>
        </div>
      )}
      <ul className="ex-grid" aria-label="Exercises">
        {shown.slice(0, limit).map((exercise) => (
          <li key={exercise.id}>
            <button
              type="button"
              className="ex-card"
              onClick={() => setOpenId(exercise.id)}
            >
              <ExerciseImage
                exercise={exercise}
                imageBase={library.imageBase}
              />
              <span className="ex-card-text">
                <strong>{exercise.name}</strong>
                <small>
                  {cap(exercise.primaryMuscles[0] ?? exercise.category)}
                  {exercise.equipment ? ` · ${exercise.equipment}` : ''}
                </small>
                {exercise.custom && (
                  <span className="badge badge-teal">Mine</span>
                )}
              </span>
            </button>
          </li>
        ))}
      </ul>
      {shown.length > limit && (
        <button
          type="button"
          className="btn btn-quiet load-more"
          onClick={() => setLimit(limit + 48)}
        >
          Show more ({shown.length - limit} left)
        </button>
      )}
      {!library.loading && !shown.length && (
        <p className="hint">No exercise matches. Try fewer filters.</p>
      )}
      {open && (
        <ExerciseDetail
          exercise={open}
          imageBase={library.imageBase}
          onClose={() => setOpenId(null)}
          onEdit={() => {
            setOpenId(null);
            setEditing(open);
          }}
        />
      )}
      {editing && (
        <ExerciseForm
          exercise={editing === 'new' ? null : editing}
          onClose={() => setEditing(null)}
        />
      )}
    </div>
  );
}
