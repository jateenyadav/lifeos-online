import { useEffect, useState } from 'react';
import {
  ArrowUpRight,
  Bell,
  BicepsFlexed,
  BrainCircuit,
  Check,
  Dumbbell,
  Heart,
  NotebookPen,
  Wallet,
} from 'lucide-react';
import { dateKey, dueOn, recentDays } from './utils.js';
import { apiRequest } from '../api.js';
import CountUp from '../ui/CountUp.jsx';
import WordReveal from '../ui/motion/WordReveal.jsx';
import Lumi, { pickMood } from '../ui/Lumi.jsx';
import { usePrefs } from '../ui/prefs.js';
import { burst } from '../ui/burst.js';
import './today.css';
import GymCard from '../gym/GymCard.jsx';
import { inr, monthKey } from '../money/format.js';

const tips = {
  happy: 'One small thing done is a good day. Pick the easiest one first.',
  proud: 'Every routine is done today. Take a breath, you earned it.',
  worried:
    'Something needs a look. A two-minute check now saves a worry later.',
  sleepy: 'It is late. Notes can wait until morning.',
  thinking: 'Getting your day ready…',
};

function useMonthMoney(onSessionExpired) {
  const [state, setState] = useState({ data: null, error: '' });
  useEffect(() => {
    const controller = new AbortController();
    apiRequest(`/money/overview?month=${monthKey()}`, {
      signal: controller.signal,
    })
      .then(
        (data) => !controller.signal.aborted && setState({ data, error: '' }),
      )
      .catch((failure) => {
        if (controller.signal.aborted) return;
        if (failure.status === 401) onSessionExpired?.();
        setState({ data: null, error: failure.message });
      });
    return () => controller.abort();
  }, [onSessionExpired]);
  return state;
}

/** Today in Classic and its colour themes: an editorial page of numbers and spaces. */
export default function TodayClassic({
  store,
  user,
  aiAvailable = false,
  onSessionExpired,
}) {
  const [prefs] = usePrefs();
  const moneyState = useMonthMoney(onSessionExpired);
  const money = moneyState.data;
  const today = dateKey();
  const routines = store.data.routines.filter((entry) => dueOn(entry, today));
  const done = routines.filter((entry) =>
    entry.completedDates.includes(today),
  ).length;
  const reminders = store.data.notes
    .filter(
      (entry) =>
        entry.kind === 'reminder' &&
        !entry.archived &&
        !entry.completed &&
        entry.dueDate <= today,
    )
    .sort((first, second) => first.dueDate.localeCompare(second.dueDate));
  const week = recentDays();
  const workouts = store.data.workouts.filter((entry) =>
    week.includes(entry.date),
  );
  const budget = money?.budget ?? null;
  const overBudget = Boolean(budget && money.spentMinor > budget.limitMinor);
  const mood = pickMood({
    hour: new Date().getHours(),
    overBudget,
    overdue: reminders.some((entry) => entry.dueDate < today),
    routinesDone: done,
    routinesTotal: routines.length,
    loading: false,
  });
  const routineShare = routines.length ? done / routines.length : 0;
  const quickActions = [
    {
      title: 'Catch a thought',
      subtitle: 'New note or reminder',
      href: '#notes/new',
      icon: NotebookPen,
      tone: 'notes',
    },
    {
      title: 'Make a little move',
      subtitle: 'Log your workout',
      href: '#workouts/new',
      icon: Dumbbell,
      tone: 'workouts',
    },
    {
      title: 'Train today',
      subtitle: 'Open the Gym',
      href: '#gym',
      icon: BicepsFlexed,
      tone: 'gym',
    },
    {
      title: 'Keep a small promise',
      subtitle: 'Add a daily routine',
      href: '#routines/new',
      icon: Heart,
      tone: 'routines',
    },
    {
      title: 'Know where it goes',
      subtitle: 'Add a payment',
      href: '#money/new',
      icon: Wallet,
      tone: 'money',
    },
    ...(aiAvailable
      ? [
          {
            title: 'Just say it',
            subtitle: 'Tell LifeOS or ask AI',
            href: '#ai',
            icon: BrainCircuit,
            tone: 'ai',
          },
        ]
      : []),
  ];
  const left = routines.length - done;
  const budgetShare = budget ? money.spentMinor / budget.limitMinor : 0;
  const dateLabel = new Date().toLocaleDateString('en-IN', {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
  });
  return (
    <>
      <section
        className="td-hero"
        data-space="today"
        data-day={String(new Date().getDate()).padStart(2, '0')}
      >
        <div className="td-hero-meta">
          <span className="td-date">{dateLabel}</span>
          <span className="td-rule" aria-hidden="true" />
        </div>
        <WordReveal
          as="h1"
          className="td-greeting"
          once="today-greeting"
          delay={120}
        >
          {`Hello, ${user.name.split(' ')[0]}`}
          <span className="greet-dot">.</span>
        </WordReveal>
        <div className="td-hero-foot">
          <div className="td-lede">
            <p>No need to do it all. Start with one small thing.</p>
            <p className="td-status">
              <span className="status-dot" aria-hidden="true" />
              {routines.length && left === 0
                ? 'Your daily routines are complete. Take a breath.'
                : `${left} ${left === 1 ? 'routine' : 'routines'} left · ${reminders.length} ${reminders.length === 1 ? 'reminder needs' : 'reminders need'} a look`}
            </p>
          </div>
          {prefs.lumi && (
            <figure className="td-lumi">
              <Lumi mood={mood} size={92} />
              <figcaption>
                <strong>Lumi</strong>
                <span>{tips[mood]}</span>
              </figcaption>
            </figure>
          )}
        </div>
      </section>

      <section className="td-metrics" aria-label="Today in numbers">
        <a className="td-metric" data-space="routines" href="#routines">
          <span className="td-metric-top">
            <span className="td-idx" aria-hidden="true">
              01
            </span>
            Daily usuals
            <Heart size={15} aria-hidden="true" />
          </span>
          <strong className="td-big">
            <CountUp value={done} />
            <span className="td-of">/{routines.length}</span>
          </strong>
          <small>Done today</small>
          <span
            className="td-ring"
            role="img"
            aria-label={`${Math.round(routineShare * 100)}% of today's routines done`}
          >
            <svg viewBox="0 0 44 44" aria-hidden="true">
              <circle className="td-ring-track" cx="22" cy="22" r="18" />
              <circle
                className="td-ring-value"
                cx="22"
                cy="22"
                r="18"
                pathLength="100"
                strokeDasharray={`${routineShare * 100} 100`}
              />
            </svg>
            <span aria-hidden="true">{Math.round(routineShare * 100)}%</span>
          </span>
        </a>
        <a className="td-metric" data-space="workouts" href="#workouts">
          <span className="td-metric-top">
            <span className="td-idx" aria-hidden="true">
              02
            </span>
            Your movement
            <Dumbbell size={15} aria-hidden="true" />
          </span>
          <strong className="td-big">
            <CountUp value={workouts.length} />
            <span className="td-of">
              {workouts.length === 1 ? ' session' : ' sessions'}
            </span>
          </strong>
          <small>Last 7 days</small>
          <ol className="td-week" aria-label="Workout days, last 7 days">
            {week.map((date, index) => {
              const active = workouts.some((entry) => entry.date === date);
              const day = new Date(`${date}T12:00:00`).toLocaleDateString(
                'en-IN',
                { weekday: 'short' },
              );
              return (
                <li
                  key={date}
                  className={active ? 'on' : ''}
                  style={{ '--w': index }}
                  title={`${day}: ${active ? 'worked out' : 'rest day'}`}
                >
                  <i aria-hidden="true" />
                  <span aria-hidden="true">{day.slice(0, 1)}</span>
                  <span className="sr-only">
                    {day}: {active ? 'worked out' : 'rest day'}
                  </span>
                </li>
              );
            })}
          </ol>
        </a>
        <a
          className={`td-metric ${overBudget ? 'is-over' : ''}`}
          data-space="money"
          href="#money"
        >
          <span className="td-metric-top">
            <span className="td-idx" aria-hidden="true">
              03
            </span>
            This month
            <Wallet size={15} aria-hidden="true" />
          </span>
          <strong className="td-big">
            {money ? <CountUp value={money.spentMinor} format={inr} /> : '—'}
          </strong>
          <small>
            {moneyState.error
              ? 'Money could not load'
              : budget
                ? `Spent · ${Math.round(budgetShare * 100)}% of ${inr(budget.limitMinor)} budget`
                : 'Spent · no budget set'}
          </small>
          {budget && (
            <span
              className="td-meter"
              role="img"
              aria-label={`${Math.round(budgetShare * 100)}% of this month's budget used`}
            >
              <span style={{ '--p': Math.min(1, budgetShare) }} />
            </span>
          )}
        </a>
        <GymCard user={user} onSessionExpired={onSessionExpired} />
      </section>

      <section className="td-quick" aria-labelledby="td-quick-title">
        <div className="td-head">
          <h2 id="td-quick-title">Start something small</h2>
          <span>Your spaces, your own pace.</span>
        </div>
        <div className="td-quick-grid">
          {quickActions.map((action, index) => {
            const Icon = action.icon;
            return (
              <a
                key={action.href}
                href={action.href}
                className="td-tile"
                data-space={action.tone}
              >
                <span className="td-tile-fill" aria-hidden="true" />
                <span className="td-tile-top" aria-hidden="true">
                  <span className="td-tile-icon">
                    <Icon size={20} />
                  </span>
                  <span className="td-idx">
                    {String(index + 1).padStart(2, '0')}
                  </span>
                </span>
                <h3>{action.title}</h3>
                <p>{action.subtitle}</p>
                <ArrowUpRight
                  className="td-tile-arrow"
                  size={22}
                  aria-hidden="true"
                />
              </a>
            );
          })}
        </div>
      </section>

      <div className="td-columns">
        <section className="td-panel" data-space="routines">
          <div className="td-head">
            <h2>Your daily usuals</h2>
            <a href="#routines">
              Open space <ArrowUpRight size={14} aria-hidden="true" />
            </a>
          </div>
          {routines.length ? (
            <div className="td-list">
              {routines.map((entry) => {
                const completed = entry.completedDates.includes(today);
                return (
                  <button
                    key={entry.id}
                    className={`td-routine ${completed ? 'is-done' : ''}`}
                    aria-pressed={completed}
                    disabled={store.saving}
                    onClick={(event) => {
                      if (!completed)
                        burst(
                          event.currentTarget.querySelector('.td-check') ??
                            event.currentTarget,
                        );
                      store.check(entry.id, today, !completed);
                    }}
                  >
                    <span className="td-check" aria-hidden="true">
                      <Check size={14} />
                    </span>
                    <span className="td-routine-text">
                      <strong>{entry.title}</strong>
                      <small>
                        {entry.time} · {entry.category}
                      </small>
                    </span>
                  </button>
                );
              })}
            </div>
          ) : (
            <div className="td-empty">
              <Heart size={24} aria-hidden="true" />
              <h3>A routine you can return to.</h3>
              <p>Add medicine, skin care, or any everyday habit.</p>
              <a href="#routines/new">
                Add your first routine <ArrowUpRight size={14} />
              </a>
            </div>
          )}
        </section>
        <section className="td-panel" data-space="notes">
          <div className="td-head">
            <h2>On your mind</h2>
            <a href="#notes">
              Open notebook <ArrowUpRight size={14} aria-hidden="true" />
            </a>
          </div>
          {reminders.length ? (
            <div className="td-list">
              {reminders.slice(0, 5).map((entry) => (
                <div
                  className={`td-reminder ${entry.dueDate < today ? 'is-late' : ''}`}
                  key={entry.id}
                >
                  <Bell size={17} aria-hidden="true" />
                  <div>
                    <strong>{entry.title}</strong>
                    <small>
                      {entry.dueDate < today ? 'Overdue' : 'Due today'} ·{' '}
                      {entry.tag}
                    </small>
                  </div>
                  <button
                    className="td-done"
                    aria-label={`Complete ${entry.title}`}
                    disabled={store.saving}
                    onClick={(event) => {
                      burst(event.currentTarget);
                      store.save('notes', { completed: true }, entry.id);
                    }}
                  >
                    <Check size={17} />
                  </button>
                </div>
              ))}
            </div>
          ) : (
            <div className="td-empty">
              <NotebookPen size={24} aria-hidden="true" />
              <h3>A little less to carry.</h3>
              <p>No reminders are due. Capture an idea while it is fresh.</p>
              <a href="#notes/new">
                Write something down <ArrowUpRight size={14} />
              </a>
            </div>
          )}
          {reminders.length > 5 && (
            <a className="td-more" href="#notes">
              See all {reminders.length} reminders
            </a>
          )}
        </section>
      </div>
      <p className="td-sign">
        You do not need a perfect day <br />
        to make a little <em>progress.</em>
      </p>
    </>
  );
}
