import { useEffect, useRef } from 'react';

/**
 * The step from the landing page into the app: a lime panel with the person's name
 * lifts away to show the dashboard. About 1.1 s, then it removes itself.
 * Purely visual; it never blocks clicks for long and is skipped with motion off.
 */
export default function Curtain({ name, onDone }) {
  const doneRef = useRef(onDone);
  useEffect(() => {
    doneRef.current = onDone;
  }, [onDone]);
  useEffect(() => {
    window.scrollTo(0, 0);
    const timer = setTimeout(() => doneRef.current?.(), 1400);
    return () => clearTimeout(timer);
  }, []);
  const first = String(name || '')
    .trim()
    .split(/\s+/)[0];
  return (
    <div className="curtain" aria-hidden="true">
      <div className="curtain-panel">
        <span className="curtain-word">
          {first ? `Hello, ${first}` : 'Welcome'}
          <i>.</i>
        </span>
      </div>
    </div>
  );
}
