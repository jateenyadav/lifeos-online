import { useState } from 'react';
import { Check, Flame, CalendarCheck } from 'lucide-react';
import { Sheet } from '../ui/Sheet.jsx';
import { MonthPicker } from '../money/parts.jsx';
import { monthKey, monthLabel } from '../money/format.js';
import { useGym } from './actions.js';
import {
  dayInfo,
  dayRecord,
  gymDaySet,
  longDay,
  slots,
  totals,
} from './data.js';
import { addDays, dayKey, gymDaysInMonth, weekStreak } from './formulas.js';
import { DayNote, GymTick } from './GymToday.jsx';
import { fmt } from './parts.jsx';
import { celebrate } from '../ui/celebrate.js';
import { lookWord } from '../ui/looks.js';
import { useLook } from '../ui/prefs.js';

const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

function monthDays(month) {
  const first = `${month}-01`;
  const lead = (new Date(`${first}T12:00:00`).getDay() + 6) % 7;
  const days = [];
  for (let key = first; key.startsWith(month); key = addDays(key, 1))
    days.push(key);
  return { lead, days };
}

export function describeDay(info) {
  const parts = [];
  if (info.gym) parts.push('gym done');
  if (info.steps) parts.push('step goal met');
  if (info.food) parts.push('ate properly');
  if (info.note) parts.push('has a note');
  return parts.length ? parts.join(', ') : 'nothing logged';
}

function DaySheet({ date, onClose }) {
  const { store, profile } = useGym();
  const look = useLook();
  const info = dayInfo(store, date, profile);
  const eaten = totals(info.meals);
  return (
    <Sheet title={longDay(date)} onClose={onClose}>
      <div className="form">
        <GymTick store={store} date={date} info={info} />
        <button
          type="button"
          className={`gym-tick ${info.food ? 'is-on' : ''}`}
          aria-pressed={info.food}
          onClick={(event) => {
            store.put('day', date, {
              ...dayRecord(store, date),
              food: !info.food,
            });
            if (!info.food)
              celebrate(event.currentTarget, lookWord(look, 'ate', ''));
          }}
        >
          <span className="gym-tick-box" aria-hidden="true">
            {info.food && <Check size={16} />}
          </span>
          <span>
            <strong>I ate properly</strong>
            <small>A hand tick, just for you.</small>
          </span>
        </button>
        <p className="hint">
          {info.health?.steps != null
            ? `${fmt(info.health.steps)} steps${info.steps ? ' · goal met' : ''}`
            : 'No steps from the phone for this day.'}
        </p>
        <section aria-label="Sessions">
          <h3 className="section-title">Sessions</h3>
          {info.sessions.length ? (
            <ul className="meal-list">
              {info.sessions.map((s) => (
                <li key={s.id}>
                  <span>
                    <strong>{s.title}</strong>
                    <small>
                      {s.type} · {s.entries.length} exercises
                    </small>
                  </span>
                </li>
              ))}
            </ul>
          ) : (
            <p className="hint">No session logged.</p>
          )}
        </section>
        <section aria-label="Meals">
          <h3 className="section-title">Meals</h3>
          {info.meals.length ? (
            <>
              <p className="hint">
                {fmt(eaten.kcal)} kcal · {fmt(eaten.proteinG)} g protein
              </p>
              <ul className="meal-list">
                {slots.map((slot) => {
                  const items = info.meals.filter((m) => m.slot === slot.id);
                  return items.length ? (
                    <li key={slot.id}>
                      <span>
                        <strong>{slot.label}</strong>
                        <small>{items.map((m) => m.name).join(', ')}</small>
                      </span>
                    </li>
                  ) : null;
                })}
              </ul>
            </>
          ) : (
            <p className="hint">No meals logged.</p>
          )}
        </section>
        <DayNote store={store} date={date} />
      </div>
    </Sheet>
  );
}

export default function GymCalendar() {
  const { store, profile } = useGym();
  const look = useLook();
  const [month, setMonth] = useState(monthKey());
  const [open, setOpen] = useState(null);
  const today = dayKey();
  const gymDays = gymDaySet(store);
  const streak = weekStreak(gymDays, profile.gymDaysPerWeek, today);
  const inMonth = gymDaysInMonth(gymDays, month);
  const { lead, days } = monthDays(month);
  return (
    <div className="gym-page">
      <div className="toolbar">
        <MonthPicker month={month} onChange={setMonth} />
      </div>
      <div className="gym-grid gym-cal-stats">
        <section className="card gym-stat" aria-label="Week streak">
          <span className="label">
            <Flame size={15} aria-hidden="true" /> Week streak
          </span>
          <strong className="mid-number" data-testid="week-streak">
            {streak} {streak === 1 ? 'week' : 'weeks'}
          </strong>
          {look !== 'classic' && (
            <span className="gym-streak-line">
              {lookWord(look, 'streak')(streak)}
            </span>
          )}
          <small className="hint">
            Weeks with {profile.gymDaysPerWeek}+ gym days. This week only counts
            once it is reached, and never breaks it early.
          </small>
        </section>
        <section className="card gym-stat" aria-label="Gym days this month">
          <span className="label">
            <CalendarCheck size={15} aria-hidden="true" /> Gym days in{' '}
            {monthLabel(month, 'short')}
          </span>
          <strong className="mid-number" data-testid="month-days">
            {inMonth}
          </strong>
        </section>
      </div>
      <section
        className="card gym-cal"
        aria-label={`Calendar for ${monthLabel(month)}`}
      >
        <ul className="gym-cal-legend" aria-label="Legend">
          <li>
            <i data-dot="gym" /> Gym
          </li>
          <li>
            <i data-dot="steps" /> Steps goal
          </li>
          <li>
            <i data-dot="food" /> Ate properly
          </li>
        </ul>
        <div className="gym-cal-grid">
          {weekdays.map((d) => (
            <span key={d} className="gym-cal-wd" aria-hidden="true">
              {d}
            </span>
          ))}
          {Array.from({ length: lead }, (_, i) => (
            <span key={`lead-${i}`} aria-hidden="true" />
          ))}
          {days.map((key) => {
            const info = dayInfo(store, key, profile);
            const label = `${longDay(key)}: ${describeDay(info)}`;
            return (
              <button
                key={key}
                type="button"
                className="gym-cal-day"
                data-today={key === today ? 'true' : undefined}
                data-future={key > today ? 'true' : undefined}
                aria-label={label}
                onClick={() => setOpen(key)}
              >
                <span className="gym-cal-num">{Number(key.slice(8))}</span>
                <span className="gym-cal-dots" aria-hidden="true">
                  {info.gym && <i data-dot="gym" />}
                  {info.steps && <i data-dot="steps" />}
                  {info.food && <i data-dot="food" />}
                </span>
                {info.note && (
                  <span className="gym-cal-note" aria-hidden="true">
                    {info.note}
                  </span>
                )}
              </button>
            );
          })}
        </div>
      </section>
      {open && <DaySheet date={open} onClose={() => setOpen(null)} />}
    </div>
  );
}
