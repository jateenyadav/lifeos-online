import { useRef, useState } from 'react';
import {
  Copy,
  Flag,
  Pencil,
  Play,
  Plus,
  Save,
  Timer,
  Trash2,
  Trophy,
  X,
  Zap,
} from 'lucide-react';
import {
  finishSession,
  startFromTemplate,
  startSession,
  templateFrom,
  useGym,
} from './actions.js';
import { useExercises, exerciseName } from './library.js';
import {
  emptySet,
  lastEntry,
  prFlags,
  sessionKcal,
  sessionTypes,
  sessionsOf,
  shortDay,
  unitLabel,
} from './data.js';
import {
  LB_PER_KG,
  fromUnit,
  round1,
  sessionMinutes,
  sessionVolume,
  setE1rm,
  toUnit,
  volume,
} from './formulas.js';
import { ExerciseImage, NumberInput, fmt, useNow } from './parts.jsx';
import { ExercisePicker } from './Exercises.jsx';
import { uuid } from './sync.js';
import { celebrate as burst } from '../ui/celebrate.js';
import { emptyCopy, lookWord } from '../ui/looks.js';
import { useLook } from '../ui/prefs.js';

const showVolume = (kg, units) =>
  `${fmt(units === 'lb' ? kg * LB_PER_KG : kg)} ${unitLabel(units)}`;

/** Weight in the user's unit; keeps the typed text while focused so lb does not jump. */
function WeightInput({ kg, units, onChange, label }) {
  const [draft, setDraft] = useState(null);
  return (
    <input
      type="number"
      inputMode="decimal"
      step="any"
      min="0"
      className="gym-num"
      aria-label={label}
      value={draft ?? toUnit(kg, units) ?? ''}
      onChange={(event) => {
        setDraft(event.target.value);
        onChange(fromUnit(event.target.value, units));
      }}
      onBlur={() => setDraft(null)}
    />
  );
}

function clock(ms) {
  const total = Math.max(0, Math.round(ms / 1000));
  return `${Math.floor(total / 60)}:${String(total % 60).padStart(2, '0')}`;
}

function SessionTimer({ session }) {
  const now = useNow(1000);
  if (!session.startedAt || session.endedAt) return null;
  const elapsed = now - Date.parse(session.startedAt);
  if (session.quick) {
    const left = 10 * 60000 - elapsed;
    return (
      <span className="gym-timer" role="timer" aria-label="Quick session timer">
        <Timer size={16} aria-hidden="true" />
        {left > 0
          ? `${clock(left)} left`
          : 'Ten minutes done. Finish or keep going.'}
      </span>
    );
  }
  return (
    <span className="gym-timer" role="timer" aria-label="Session time">
      <Timer size={16} aria-hidden="true" /> {clock(elapsed)}
    </span>
  );
}

function EntryCard({ session, index, library, onChange, onCelebrate }) {
  const { store, profile } = useGym();
  const look = useLook();
  const entry = session.entries[index];
  const exercise = library.byId.get(entry.exerciseId);
  const name = exerciseName(library, entry.exerciseId);
  const units = profile.units;
  const timed = ['cardio', 'stretching'].includes(exercise?.category);
  const flags = prFlags(store, session, index);
  const last = lastEntry(store, entry.exerciseId, session);
  const setSets = (sets) => {
    const entries = session.entries.map((e, i) =>
      i === index ? { ...e, sets } : e,
    );
    onChange({ ...session, entries });
  };
  const changeSet = (setIndex, values) => {
    const sets = entry.sets.map((s, i) =>
      i === setIndex ? { ...s, ...values } : s,
    );
    setSets(sets);
    if (values.done) {
      const next = {
        ...session,
        entries: session.entries.map((e, i) =>
          i === index ? { ...e, sets } : e,
        ),
      };
      if (prFlags(store, next, index)[setIndex]) {
        onCelebrate(`${session.id}:${index}:${setIndex}`, name, sets[setIndex]);
        return true;
      }
    }
    return false;
  };
  const addSet = () => {
    const previous = entry.sets.at(-1);
    setSets(
      [
        ...entry.sets,
        emptySet(
          previous
            ? {
                reps: previous.reps,
                weightKg: previous.weightKg,
                durationSec: previous.durationSec,
              }
            : {},
        ),
      ].slice(0, 30),
    );
  };
  const sameAsLast = () =>
    last &&
    setSets(
      last.entry.sets.map((s) =>
        emptySet({
          reps: s.reps,
          weightKg: s.weightKg,
          durationSec: s.durationSec,
          distanceM: s.distanceM,
          warmup: s.warmup,
        }),
      ),
    );
  const remove = () =>
    onChange({
      ...session,
      entries: session.entries.filter((_, i) => i !== index),
    });
  const vol = volume(entry.sets);
  return (
    <section className="card gym-entry" aria-label={name}>
      <header className="gym-entry-head">
        <ExerciseImage
          exercise={exercise}
          imageBase={library.imageBase}
          size="thumb"
        />
        <div>
          <h3>{name}</h3>
          <small className="hint">
            {last
              ? `Last time ${shortDay(last.session.date)}: ${last.entry.sets
                  .filter((s) => !s.warmup)
                  .map((s) =>
                    s.weightKg
                      ? `${s.reps ?? '–'}×${toUnit(s.weightKg, units)}`
                      : `${s.reps ?? '–'}`,
                  )
                  .join(', ')}`
              : 'First time logging this one.'}
          </small>
        </div>
        <div className="row-actions">
          {last && (
            <button
              type="button"
              className="btn btn-quiet btn-sm"
              onClick={sameAsLast}
            >
              <Copy size={14} aria-hidden="true" /> Same as last time
            </button>
          )}
          <button
            type="button"
            className="icon-button"
            aria-label={`Remove ${name}`}
            onClick={remove}
          >
            <X size={16} />
          </button>
        </div>
      </header>
      <table className="sets-table">
        <thead>
          <tr>
            <th scope="col">Set</th>
            {timed ? (
              <th scope="col">Minutes</th>
            ) : (
              <>
                <th scope="col">Reps</th>
                <th scope="col">{unitLabel(units)}</th>
              </>
            )}
            <th scope="col">Warm-up</th>
            <th scope="col">Done</th>
            {!timed && <th scope="col">e1RM</th>}
            <th scope="col">
              <span className="sr-only">Remove</span>
            </th>
          </tr>
        </thead>
        <tbody>
          {entry.sets.map((set, setIndex) => {
            const label = `${name} set ${setIndex + 1}`;
            const est = setE1rm(set);
            return (
              <tr key={setIndex} data-done={set.done} data-warmup={set.warmup}>
                <th scope="row">{set.warmup ? 'W' : setIndex + 1}</th>
                {timed ? (
                  <td>
                    <NumberInput
                      label={`${label} minutes`}
                      min="0"
                      value={
                        set.durationSec != null
                          ? round1(set.durationSec / 60)
                          : null
                      }
                      onChange={(v) =>
                        changeSet(setIndex, {
                          durationSec:
                            v == null
                              ? null
                              : Math.min(86400, Math.round(v * 60)),
                        })
                      }
                    />
                  </td>
                ) : (
                  <>
                    <td>
                      <NumberInput
                        label={`${label} reps`}
                        step="1"
                        min="0"
                        value={set.reps}
                        onChange={(v) =>
                          changeSet(setIndex, {
                            reps:
                              v == null
                                ? null
                                : Math.min(200, Math.max(0, Math.round(v))),
                          })
                        }
                      />
                    </td>
                    <td>
                      <WeightInput
                        label={`${label} weight in ${unitLabel(units)}`}
                        kg={set.weightKg}
                        units={units}
                        onChange={(kg) =>
                          changeSet(setIndex, {
                            weightKg:
                              kg == null
                                ? null
                                : Math.min(1000, Math.max(0, kg)),
                          })
                        }
                      />
                    </td>
                  </>
                )}
                <td>
                  <input
                    type="checkbox"
                    aria-label={`${label} warm-up`}
                    checked={set.warmup}
                    onChange={(event) =>
                      changeSet(setIndex, { warmup: event.target.checked })
                    }
                  />
                </td>
                <td>
                  <input
                    type="checkbox"
                    aria-label={`${label} done`}
                    checked={set.done}
                    onChange={(event) => {
                      const target = event.target;
                      const pr = changeSet(setIndex, { done: target.checked });
                      if (target.checked)
                        burst(target, lookWord(look, pr ? 'pr' : 'set', ''));
                    }}
                  />
                </td>
                {!timed && (
                  <td className="e1rm-cell">
                    {est != null ? fmt(toUnit(est, units), 1) : '—'}
                    {flags[setIndex] && (
                      <span className="badge badge-pr" title="Personal best">
                        <Trophy size={12} aria-hidden="true" /> PR
                      </span>
                    )}
                  </td>
                )}
                <td>
                  <button
                    type="button"
                    className="icon-button"
                    aria-label={`Remove ${label}`}
                    onClick={() =>
                      setSets(entry.sets.filter((_, i) => i !== setIndex))
                    }
                  >
                    <Trash2 size={14} />
                  </button>
                </td>
              </tr>
            );
          })}
        </tbody>
      </table>
      <footer className="gym-entry-foot">
        <button
          type="button"
          className="btn btn-quiet btn-sm"
          disabled={entry.sets.length >= 30}
          onClick={addSet}
        >
          <Plus size={14} aria-hidden="true" /> Add set
        </button>
        {!timed && (
          <span className="hint" data-testid={`volume-${index}`}>
            Volume {showVolume(vol, units)}
          </span>
        )}
      </footer>
    </section>
  );
}

function SessionEditor({ session, onDone }) {
  const { store, profile } = useGym();
  const look = useLook();
  const library = useExercises(store);
  const [picking, setPicking] = useState(false);
  const [templateName, setTemplateName] = useState(null);
  const [cheer, setCheer] = useState('');
  const celebrated = useRef(new Set());
  useNow(30000); // keeps the calorie estimate fresh while it runs
  const save = (next) => store.put('session', session.id, next);
  const units = profile.units;
  const kcal = sessionKcal(session, profile);
  const minutes = sessionMinutes(session);
  const running = session.startedAt && !session.endedAt;
  const addExercise = (exercise) => {
    setPicking(false);
    if (session.entries.length >= 40) return;
    const last = lastEntry(store, exercise.id, session);
    const sets = last
      ? last.entry.sets.map((s) =>
          emptySet({
            reps: s.reps,
            weightKg: s.weightKg,
            durationSec: s.durationSec,
            warmup: s.warmup,
          }),
        )
      : [emptySet()];
    save({
      ...session,
      entries: [
        ...session.entries,
        { exerciseId: exercise.id, note: '', sets },
      ],
    });
  };
  const celebrate = (key, name, set) => {
    if (celebrated.current.has(key)) return;
    celebrated.current.add(key);
    setCheer(
      `New personal best on ${name}: ${set.reps} × ${toUnit(set.weightKg, units)} ${unitLabel(units)}!`,
    );
  };
  return (
    <section className="gym-session" aria-label="Session">
      <div className="card hero-card gym-session-head">
        <div className="form-grid">
          <label className="field">
            <span>Session name</span>
            <input
              value={session.title}
              maxLength={80}
              onChange={(event) =>
                save({ ...session, title: event.target.value || 'Workout' })
              }
            />
          </label>
          <label className="field">
            <span>Type</span>
            <select
              value={session.type}
              onChange={(event) =>
                save({ ...session, type: event.target.value })
              }
            >
              {sessionTypes.map((t) => (
                <option key={t}>{t}</option>
              ))}
            </select>
          </label>
          {!running && (
            <label className="field">
              <span>Date</span>
              <input
                type="date"
                value={session.date}
                onChange={(event) =>
                  event.target.value &&
                  save({ ...session, date: event.target.value })
                }
              />
            </label>
          )}
        </div>
        <div className="gym-session-meta">
          <SessionTimer session={session} />
          <span data-testid="session-volume">
            Volume <b>{showVolume(sessionVolume(session), units)}</b>
          </span>
          <span data-testid="session-kcal">
            About <b>{fmt(kcal.kcal)}</b> kcal
            {kcal.source === 'hr'
              ? ' (heart rate)'
              : kcal.source === 'watch'
                ? ' (watch)'
                : ' (estimate)'}
          </span>
          {minutes != null && !running && <span>{fmt(minutes)} min</span>}
        </div>
      </div>
      {cheer && (
        <p className="gym-cheer" role="status">
          <Trophy size={18} aria-hidden="true" /> {cheer}
        </p>
      )}
      {session.entries.map((entry, index) => (
        <EntryCard
          key={`${entry.exerciseId}-${index}`}
          session={session}
          index={index}
          library={library}
          onChange={save}
          onCelebrate={celebrate}
        />
      ))}
      {!session.entries.length && (
        <p className="hint">Add your first exercise to start logging sets.</p>
      )}
      <div className="row-actions wrap">
        <button
          type="button"
          className="btn btn-quiet"
          onClick={() => setPicking(true)}
        >
          <Plus size={16} aria-hidden="true" /> Add exercise
        </button>
        {templateName === null ? (
          <button
            type="button"
            className="btn btn-quiet"
            disabled={!session.entries.length}
            onClick={() => setTemplateName(session.title)}
          >
            <Save size={16} aria-hidden="true" /> Save as template
          </button>
        ) : (
          <form
            className="inline-form"
            onSubmit={(event) => {
              event.preventDefault();
              const name = templateName.trim();
              if (!name) return;
              store.put('template', uuid(), templateFrom(session, name));
              setTemplateName(null);
              setCheer(`Saved “${name}” as a template.`);
            }}
          >
            <label className="field">
              <span>Template name</span>
              <input
                value={templateName}
                maxLength={60}
                onChange={(event) => setTemplateName(event.target.value)}
              />
            </label>
            <button type="submit" className="btn btn-quiet">
              Save template
            </button>
          </form>
        )}
        {running ? (
          <button
            type="button"
            className="btn btn-primary"
            onClick={(event) => {
              burst(event.currentTarget, lookWord(look, 'finish', ''));
              finishSession(store, session, profile);
              onDone();
            }}
          >
            <Flag size={16} aria-hidden="true" /> Finish session
          </button>
        ) : (
          <button type="button" className="btn btn-primary" onClick={onDone}>
            Done editing
          </button>
        )}
      </div>
      <label className="field">
        <span>Session note</span>
        <textarea
          rows={2}
          maxLength={2000}
          value={session.note}
          onChange={(event) => save({ ...session, note: event.target.value })}
        />
      </label>
      {picking && (
        <ExercisePicker
          onPick={addExercise}
          onClose={() => setPicking(false)}
        />
      )}
    </section>
  );
}

function StartPanel({ onQuick }) {
  const { store } = useGym();
  const library = useExercises(store);
  const templates = [...store.list('template')].sort((a, b) =>
    a.name.localeCompare(b.name),
  );
  return (
    <section className="card hero-card gym-start" aria-label="Start a workout">
      <div>
        <h2>Ready when you are</h2>
        <p className="hint">Start empty, from a template, or do ten minutes.</p>
      </div>
      <div className="row-actions wrap">
        <button
          type="button"
          className="btn btn-primary"
          onClick={() => startSession(store)}
        >
          <Play size={16} aria-hidden="true" /> Start session
        </button>
        <button type="button" className="btn btn-quiet" onClick={onQuick}>
          <Zap size={16} aria-hidden="true" /> Quick session (10 min)
        </button>
      </div>
      {templates.length > 0 && (
        <ul className="gym-templates" aria-label="Templates">
          {templates.map((template) => (
            <li key={template.id}>
              <div>
                <strong>{template.name}</strong>
                <small>
                  {template.items
                    .map((item) => exerciseName(library, item.exerciseId))
                    .join(', ')}
                </small>
              </div>
              <button
                type="button"
                className="btn btn-quiet btn-sm"
                onClick={() => startFromTemplate(store, template)}
              >
                <Play size={14} aria-hidden="true" /> Start {template.name}
              </button>
              <button
                type="button"
                className="icon-button"
                aria-label={`Delete template ${template.name}`}
                onClick={() =>
                  window.confirm(`Delete the template “${template.name}”?`) &&
                  store.remove('template', template.id)
                }
              >
                <Trash2 size={15} />
              </button>
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}

export default function Workout({ onQuick }) {
  const { store, profile } = useGym();
  const look = useLook();
  const sessions = sessionsOf(store);
  const active = sessions.find((s) => s.startedAt && !s.endedAt);
  const [editingId, setEditingId] = useState(null);
  const current = (editingId && store.get('session', editingId)) || active;
  const past = sessions.filter((s) => s.id !== current?.id);
  return (
    <div className="gym-page">
      {current ? (
        <SessionEditor
          key={current.id}
          session={current}
          onDone={() => setEditingId(null)}
        />
      ) : (
        <StartPanel onQuick={onQuick} />
      )}
      <section className="card list-card" aria-label="Past sessions">
        <header className="card-head">
          <h2>Past sessions</h2>
        </header>
        {past.length ? (
          <ul className="gym-past">
            {past.slice(0, 30).map((session) => {
              const sets = session.entries.reduce(
                (n, e) => n + e.sets.filter((s) => s.done && !s.warmup).length,
                0,
              );
              return (
                <li key={session.id}>
                  <div>
                    <strong>
                      {session.title}
                      {session.quick && (
                        <span className="badge badge-info">Quick</span>
                      )}
                    </strong>
                    <small>
                      {shortDay(session.date)} · {session.type} · {sets} sets ·{' '}
                      {showVolume(sessionVolume(session), profile.units)}
                      {session.kcal != null
                        ? ` · ${fmt(session.kcal)} kcal`
                        : ''}
                    </small>
                  </div>
                  <button
                    type="button"
                    className="icon-button"
                    aria-label={`Edit ${session.title} on ${shortDay(session.date)}`}
                    onClick={() => setEditingId(session.id)}
                  >
                    <Pencil size={15} />
                  </button>
                  <button
                    type="button"
                    className="icon-button danger"
                    aria-label={`Delete ${session.title} on ${shortDay(session.date)}`}
                    onClick={() =>
                      window.confirm(
                        `Delete “${session.title}”? This cannot be undone.`,
                      ) && store.remove('session', session.id)
                    }
                  >
                    <Trash2 size={15} />
                  </button>
                </li>
              );
            })}
          </ul>
        ) : (
          <p className="hint pad">
            {look === 'classic'
              ? 'Your finished sessions will show up here.'
              : `${emptyCopy(look, '').title} Your finished sessions show up here.`}
          </p>
        )}
      </section>
    </div>
  );
}
