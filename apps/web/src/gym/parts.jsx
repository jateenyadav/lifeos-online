import { useEffect, useState } from 'react';
import { CloudOff, Minus, Plus, RefreshCw } from 'lucide-react';
import { useMotion } from '../ui/prefs.js';

/** Ticks every `ms` so timers and "now" stay fresh without calling Date.now() in render. */
export function useNow(ms = 1000) {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => {
    const timer = setInterval(() => setNow(Date.now()), ms);
    return () => clearInterval(timer);
  }, [ms]);
  return now;
}

/**
 * A progress ring that never turns red (docs/GYM.md §6): past the goal it fills
 * in a calm neutral colour instead.
 */
export function GymRing({ value, max, size = 120, label, children }) {
  const share = max > 0 ? value / max : 0;
  const state = share > 1 ? 'over' : share >= 1 ? 'full' : 'ok';
  return (
    <div
      className="gym-ring"
      data-tone={state}
      style={{ width: size, height: size }}
      role="img"
      aria-label={label}
    >
      <svg viewBox="0 0 42 42" aria-hidden="true">
        <circle
          cx="21"
          cy="21"
          r="17"
          pathLength="100"
          className="gym-ring-track"
        />
        {share > 0 && (
          <circle
            cx="21"
            cy="21"
            r="17"
            pathLength="100"
            className="gym-ring-fill"
            strokeDasharray={`${Math.min(100, share * 100)} 100`}
          />
        )}
      </svg>
      <div className="gym-ring-center" aria-hidden="true">
        {children}
      </div>
    </div>
  );
}

/** A thin bar: mint while filling, a calm neutral colour past the goal. Never red. */
export function GymMeter({ value, max, label, tone = 'ok' }) {
  const share = max > 0 ? Math.min(1, value / max) : 0;
  return (
    <span
      className="gym-meter"
      data-tone={max > 0 && value > max ? 'neutral' : tone}
      role="meter"
      aria-valuemin={0}
      aria-valuemax={Math.round(max)}
      aria-valuenow={Math.round(Math.min(value, max))}
      aria-label={label}
    >
      <i style={{ width: `${share * 100}%` }} />
    </span>
  );
}

/** "All changes saved", "Saving…" or a friendly offline line with Try again. */
const colNames = {
  profile: 'Settings',
  exercise: 'Exercise',
  template: 'Template',
  session: 'Session',
  food: 'Food',
  meal: 'Meal',
  day: 'Day',
  body: 'Body entry',
};
/** Changes the server refused. They stay on this device; editing them again retries. */
function Parked({ items }) {
  if (!items?.length) return null;
  return (
    <ul className="gym-parked" role="alert" aria-label="Not synced">
      {items.map((item) => (
        <li key={`${item.col}:${item.id}`}>
          {colNames[item.col] ?? item.col} not synced: {item.error}
        </li>
      ))}
    </ul>
  );
}

export function SyncStatus({ snap, onRetry }) {
  return (
    <>
      <SyncLine snap={snap} onRetry={onRetry} />
      <Parked items={snap.parked} />
    </>
  );
}

function SyncLine({ snap, onRetry }) {
  if (snap.status === 'offline' || snap.status === 'error')
    return (
      <div className="notice notice-warn gym-sync-note" role="alert">
        <CloudOff size={18} aria-hidden="true" />
        <span>{snap.error}</span>
        <button
          type="button"
          className="btn btn-quiet btn-sm"
          onClick={onRetry}
        >
          <RefreshCw size={14} aria-hidden="true" /> Try again
        </button>
      </div>
    );
  return (
    <p className="gym-sync" role="status" aria-live="polite">
      <span
        className="gym-sync-dot"
        data-state={snap.status}
        aria-hidden="true"
      />
      {snap.status === 'syncing' || snap.pending
        ? 'Saving…'
        : snap.synced
          ? 'All changes saved'
          : 'Loading your gym data…'}
    </p>
  );
}

/**
 * The exercise picture: frame 0, frame 1 on hover. With `loop` it swaps by itself
 * (with reduced motion both frames show side by side instead).
 */
export function ExerciseImage({
  exercise,
  imageBase,
  loop = false,
  size = 'card',
}) {
  const motion = useMotion();
  const [frame, setFrame] = useState(0);
  const images = exercise?.images ?? [];
  const animate = loop && motion && images.length > 1;
  useEffect(() => {
    if (!animate) return undefined;
    const timer = setInterval(() => setFrame((f) => (f ? 0 : 1)), 900);
    return () => clearInterval(timer);
  }, [animate]);
  if (!images.length || !imageBase)
    return (
      <span className={`ex-image ex-${size} is-empty`} aria-hidden="true">
        {(exercise?.name ?? '?').slice(0, 1)}
      </span>
    );
  if (loop && !motion)
    return (
      <span className={`ex-image ex-${size} is-pair`}>
        {images.slice(0, 2).map((path, index) => (
          <img
            key={path}
            src={imageBase + path}
            alt={`${exercise.name}, ${index ? 'end' : 'start'} position`}
            loading="lazy"
          />
        ))}
      </span>
    );
  return (
    <span
      className={`ex-image ex-${size} ${animate ? 'is-looping' : 'is-hover'}`}
    >
      <img
        src={imageBase + images[0]}
        alt={loop ? `${exercise.name}, start and end position` : ''}
        loading="lazy"
        data-on={!animate || frame === 0 ? 'true' : 'false'}
      />
      {images[1] && (
        <img
          className="ex-frame-2"
          src={imageBase + images[1]}
          alt=""
          loading="lazy"
          data-on={animate && frame === 1 ? 'true' : 'false'}
        />
      )}
    </span>
  );
}

/** − value + for servings (0.25 .. 20). */
export function QtyStepper({ value, onChange, label, min = 0.25, max = 20 }) {
  const next = (delta) => {
    const raw = Math.round((value + delta) * 4) / 4;
    onChange(Math.min(max, Math.max(min, raw)));
  };
  return (
    <span className="qty-stepper" role="group" aria-label={label}>
      <button
        type="button"
        className="icon-button"
        aria-label={`Less: ${label}`}
        disabled={value <= min}
        onClick={() => next(value <= 1 ? -0.25 : -0.5)}
      >
        <Minus size={15} />
      </button>
      <output>{value}</output>
      <button
        type="button"
        className="icon-button"
        aria-label={`More: ${label}`}
        disabled={value >= max}
        onClick={() => next(value < 1 ? 0.25 : 0.5)}
      >
        <Plus size={15} />
      </button>
    </span>
  );
}

/** A number input that reports a number, or null when empty. */
export function NumberInput({
  value,
  onChange,
  label,
  step = 'any',
  className = '',
  ...rest
}) {
  return (
    <input
      type="number"
      inputMode="decimal"
      className={`gym-num ${className}`}
      aria-label={label}
      step={step}
      value={value ?? ''}
      onChange={(event) =>
        onChange(event.target.value === '' ? null : Number(event.target.value))
      }
      {...rest}
    />
  );
}

export const fmt = (value, digits = 0) =>
  value == null || Number.isNaN(value)
    ? '—'
    : Number(value).toLocaleString('en-IN', {
        maximumFractionDigits: digits,
        minimumFractionDigits: 0,
      });
