import { useEffect, useRef, useState } from 'react';
import {
  Check,
  Dumbbell,
  Heart,
  MessageCircle,
  NotebookPen,
  Pause,
  Play,
  Sun,
  Wallet,
} from 'lucide-react';
import { Digits } from '../ui/CountUp.jsx';
import { burst } from '../ui/burst.js';
import { inr } from '../money/format.js';

const NAV = [
  { id: 'today', label: 'Today', icon: Sun },
  { id: 'notes', label: 'Notes', icon: NotebookPen },
  { id: 'workouts', label: 'Gym', icon: Dumbbell },
  { id: 'routines', label: 'Routines', icon: Heart },
  { id: 'money', label: 'Money', icon: Wallet },
  { id: 'ai', label: 'Ask LifeOS', icon: MessageCircle },
];

const HABITS = [
  { title: 'Drink 8 glasses of water', tag: 'Health', at: 1 },
  { title: '20 minute walk', tag: 'Morning', at: 4 },
  { title: 'Read 10 pages', tag: 'Evening', at: 6 },
  { title: 'Night skin care', tag: 'Evening', at: 99 },
];
const BARS = [42, 0, 74, 56, 0, 88, 34];
const DAYS = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const SPEND = [
  { cat: 'Shopping', width: 34 },
  { cat: 'Food', width: 17 },
  { cat: 'Bills', width: 8 },
  { cat: 'Travel', width: 5 },
];
const NOTE = 'Pay Rahul back for the cab';

const STEP_MS = 850;
const LAST_STEP = 12; // then the loop starts over
const FINAL = 9; // the finished picture, used when motion is off

/**
 * A working miniature of the LifeOS Today screen. On a loop, routines tick off with
 * a small burst, the habit ring fills, workout bars rise, the month's spending rolls
 * up and a reminder types itself. It has a pause button, stops off screen and shows
 * the finished state when motion is off.
 */
export default function AppFrame({ moving }) {
  const frameRef = useRef(null);
  const checkRefs = useRef([]);
  const [step, setStep] = useState(moving ? 0 : FINAL);
  const [paused, setPaused] = useState(false);
  const [visible, setVisible] = useState(false);
  const playing = moving && !paused && visible;

  useEffect(() => {
    if (!moving || typeof IntersectionObserver !== 'function') return undefined;
    const observer = new IntersectionObserver(
      ([entry]) => setVisible(entry.isIntersecting),
      { threshold: 0.25 },
    );
    observer.observe(frameRef.current);
    return () => observer.disconnect();
  }, [moving]);

  useEffect(() => {
    if (!playing) return undefined;
    const timer = setInterval(
      () => setStep((value) => (value >= LAST_STEP ? 0 : value + 1)),
      STEP_MS,
    );
    return () => clearInterval(timer);
  }, [playing]);

  const shown = moving ? step : FINAL;
  const done = HABITS.filter((habit) => shown >= habit.at).length;

  // A burst the moment a routine is ticked.
  useEffect(() => {
    if (!playing) return;
    const index = HABITS.findIndex((habit) => habit.at === step);
    if (index >= 0) burst(checkRefs.current[index], { count: 9 });
  }, [step, playing]);

  // The reminder types itself, one letter at a time.
  const [typed, setTyped] = useState(moving ? 0 : NOTE.length);
  const typing = moving && shown >= 5;
  useEffect(() => {
    if (!typing) return undefined;
    const timer = setInterval(
      () =>
        setTyped((count) => {
          if (count >= NOTE.length) clearInterval(timer);
          return Math.min(NOTE.length, count + 1);
        }),
      38,
    );
    return () => {
      clearInterval(timer);
      setTyped(0);
    };
  }, [typing]);
  const letters = moving ? (typing ? typed : 0) : NOTE.length;

  const spent = shown >= 3 ? 4684800 : 3821000;

  return (
    <div
      className="app-frame"
      ref={frameRef}
      data-step={shown}
      data-playing={playing ? 'yes' : 'no'}
    >
      <div className="af-bar">
        <span className="af-lights" aria-hidden="true">
          <i />
          <i />
          <i />
        </span>
        <span className="af-title">LifeOS · Today</span>
        {moving && (
          <button
            type="button"
            className="af-pause"
            onClick={() => setPaused(!paused)}
            aria-pressed={paused}
            aria-label={paused ? 'Play the preview' : 'Pause the preview'}
          >
            {paused ? <Play size={13} /> : <Pause size={13} />}
          </button>
        )}
      </div>
      <div className="af-body" aria-hidden="true">
        <nav className="af-side">
          <span className="af-brand">
            life<b>OS</b>
          </span>
          {NAV.map(({ id, label, icon: Icon }) => (
            <span
              key={id}
              data-space={id}
              className={id === 'today' ? 'af-nav is-on' : 'af-nav'}
            >
              <Icon size={15} />
              {label}
            </span>
          ))}
        </nav>
        <div className="af-main">
          <div className="af-head">
            <span className="af-eyebrow">Your day, a little lighter</span>
            <strong className="af-hello">
              Hello, Aarav<i>.</i>
            </strong>
          </div>
          <div className="af-grid">
            <div className="af-card af-habits" data-space="routines">
              <svg viewBox="0 0 44 44" className="af-ring">
                <circle cx="22" cy="22" r="18" />
                <circle
                  cx="22"
                  cy="22"
                  r="18"
                  pathLength="100"
                  style={{ strokeDashoffset: 100 - done * 25 }}
                />
              </svg>
              <div>
                <b>
                  {done} / {HABITS.length}
                </b>
                <small>Routines done</small>
              </div>
            </div>
            <div className="af-card af-workouts" data-space="workouts">
              <div className="af-bars">
                {BARS.map((height, index) => (
                  <span key={index}>
                    <i
                      style={{
                        '--h': `${shown >= 2 ? Math.max(height, 6) : 6}%`,
                        '--k': index,
                      }}
                      className={height ? '' : 'rest'}
                    />
                    <em>{DAYS[index]}</em>
                  </span>
                ))}
              </div>
              <div>
                <b>5 sessions</b>
                <small>This week</small>
              </div>
            </div>
            <div className="af-card af-money" data-space="money">
              <small>Spent this month</small>
              <b className="af-amount">
                <Digits text={inr(spent)} />
              </b>
              <span className="af-spend">
                {SPEND.map(({ cat, width }) => (
                  <i
                    key={cat}
                    data-cat={cat}
                    style={{ width: `${shown >= 3 ? width : width * 0.8}%` }}
                  />
                ))}
              </span>
              <small>{shown >= 3 ? '64%' : '52%'} of ₹75,000 budget</small>
            </div>
            <div className="af-card af-list" data-space="routines">
              <span className="af-card-title">Today’s routines</span>
              {HABITS.map((habit, index) => {
                const checked = shown >= habit.at;
                return (
                  <span
                    key={habit.title}
                    className={checked ? 'af-row is-done' : 'af-row'}
                  >
                    <span
                      className="af-check"
                      ref={(node) => {
                        checkRefs.current[index] = node;
                      }}
                    >
                      <Check size={12} strokeWidth={3} />
                    </span>
                    <span className="af-row-title">{habit.title}</span>
                    <span className="af-tag">{habit.tag}</span>
                  </span>
                );
              })}
            </div>
            <div className="af-card af-note" data-space="notes">
              <span className="af-card-title">Reminder</span>
              <span className="af-typed">
                {NOTE.slice(0, letters)}
                <i className="af-caret" />
              </span>
              <span className="af-due">Tomorrow · 9:00</span>
              <span className={shown >= 7 ? 'af-khata is-in' : 'af-khata'}>
                <span>You owe Rahul</span>
                <b>₹640</b>
              </span>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
