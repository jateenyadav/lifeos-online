import { useEffect, useRef, useState } from 'react';
import { useLook, useMotion } from './prefs.js';

/**
 * Counts a number up once on first show (ease-out: 650 ms in Classic, 1.2 s in Beast
 * Mode and Level Up). Static when motion is off.
 */
export default function CountUp({ value, format = String, className = '' }) {
  const moving = useMotion();
  const duration = useLook() === 'classic' ? 650 : 1200;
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
