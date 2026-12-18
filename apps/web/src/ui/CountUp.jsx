import { useEffect, useRef, useState } from 'react';
import { useLook, useMotion } from './prefs.js';

/**
 * Rolling digits: every digit is a little column 0–9 that slides to its number.
 * Screen readers get the plain text once; the columns are hidden from them.
 * `roll` false shows zeros (the start position); true slides every column home.
 */
export function Digits({ text, roll = true, className = '' }) {
  const chars = [...String(text)];
  return (
    <span className={`odo ${className}`.trim()}>
      <span className="odo-sr">{text}</span>
      <span className="odo-row" aria-hidden="true">
        {chars.map((char, index) => {
          // Keyed from the right so units stay put when the number grows.
          const place = chars.length - index;
          if (!/\d/.test(char))
            return (
              <span key={`c${place}`} className="odo-ch">
                {char === ' ' ? '\u00a0' : char}
              </span>
            );
          return (
            <span
              key={`d${place}`}
              className="odo-col"
              style={{ '--d': roll ? Number(char) : 0, '--i': place }}
            >
              {/* sizes the column to its own digit, so a narrow 1 leaves no gap */}
              <span className="odo-ghost">{char}</span>
              <span className="odo-strip">
                {'0123456789'.split('').map((digit) => (
                  <span key={digit}>{digit}</span>
                ))}
              </span>
            </span>
          );
        })}
      </span>
    </span>
  );
}

const canAnimate =
  typeof requestAnimationFrame === 'function' &&
  typeof IntersectionObserver === 'function';

/**
 * Classic: a number that rolls in like an odometer the first time it scrolls into
 * view and rolls again whenever it changes. Plain text when motion is off.
 */
function RollingNumber({ value, format = String, className = '' }) {
  const moving = useMotion() && canAnimate;
  const element = useRef(null);
  const [seen, setSeen] = useState(false);

  useEffect(() => {
    if (!moving || seen || !element.current) return undefined;
    const observer = new IntersectionObserver(
      ([entry]) => {
        if (!entry?.isIntersecting) return;
        observer.disconnect();
        // one frame at zero first, so the columns have somewhere to roll from
        requestAnimationFrame(() => setSeen(true));
      },
      { threshold: 0.3 },
    );
    observer.observe(element.current);
    return () => observer.disconnect();
  }, [moving, seen]);

  const text = format(value);
  return (
    <span ref={element} className={`count-up ${className}`.trim()}>
      {moving ? <Digits text={text} roll={seen} /> : text}
    </span>
  );
}

/**
 * Beast Mode and Level Up: counts a number up once on first show (ease-out, 1.2 s).
 * Static when motion is off.
 */
function CountingNumber({ value, format = String, className = '' }) {
  const moving = useMotion();
  const duration = 1200;
  const [shown, setShown] = useState(moving ? 0 : value);
  const started = useRef(false);
  useEffect(() => {
    if (
      !moving ||
      started.current ||
      typeof requestAnimationFrame !== 'function'
    ) {
      setShown(value);
      return undefined;
    }
    const begin = performance.now();
    let frame;
    const tick = (now) => {
      const progress = Math.min(1, (now - begin) / duration);
      const eased = 1 - (1 - progress) ** 3;
      setShown(progress >= 1 ? value : Math.round(value * eased));
      if (progress < 1) frame = requestAnimationFrame(tick);
      else started.current = true;
    };
    frame = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(frame);
  }, [value, moving, duration]);
  return <span className={`count-up ${className}`}>{format(shown)}</span>;
}

/** A number that animates in: an odometer roll in Classic, a count-up in the loud looks. */
export default function CountUp(props) {
  return useLook() === 'classic' ? (
    <RollingNumber {...props} />
  ) : (
    <CountingNumber {...props} />
  );
}

/**
 * A stat value written as text, such as "102 min" or "3 / 7": every number in it
 * animates in (odometer in Classic, count-up in the loud looks). Anything that is
 * not plain text or a number passes through untouched.
 */
export function RollText({ value }) {
  const look = useLook();
  if (typeof value !== 'string' && typeof value !== 'number') return value;
  const text = String(value);
  if (!/\d/.test(text)) return text;
  if (look === 'classic') return <RollingNumber value={text} />;
  return <CountingText text={text} />;
}

/** Counts every whole number inside a piece of text up from zero, once. */
function CountingText({ text }) {
  const moving = useMotion() && typeof requestAnimationFrame === 'function';
  const [step, setProgress] = useState(0);
  const progress = moving ? step : 1;
  useEffect(() => {
    if (!moving) return undefined;
    const begin = performance.now();
    let frame;
    const tick = (now) => {
      const t = Math.min(1, (now - begin) / 1100);
      setProgress(1 - (1 - t) ** 3);
      if (t < 1) frame = requestAnimationFrame(tick);
    };
    frame = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(frame);
  }, [moving, text]);
  if (progress >= 1) return <span className="count-up">{text}</span>;
  const shown = text.replace(/\d+/g, (digits) =>
    String(Math.round(Number(digits) * progress)),
  );
  return (
    <span className="count-up">
      <span className="odo-sr">{text}</span>
      <span aria-hidden="true">{shown}</span>
    </span>
  );
}
