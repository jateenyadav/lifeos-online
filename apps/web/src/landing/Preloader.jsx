import { useEffect, useRef, useState } from 'react';

const KEY = 'lifeos.intro';

/** True when the preloader should play: motion on and not yet seen this visit. */
export function shouldPreload(moving) {
  if (!moving) return false;
  try {
    return window.sessionStorage.getItem(KEY) !== 'seen';
  } catch {
    return true;
  }
}

/**
 * A short opening: a counter runs 000 to 100 over the word LifeOS, then two panels
 * part like a curtain and the hero enters. About 1.8 s. Plays once per visit.
 * Clicking or pressing a key skips it.
 */
export default function Preloader({ onDone }) {
  const [count, setCount] = useState(0);
  const [leaving, setLeaving] = useState(false);
  const finished = useRef(false);
  const rootRef = useRef(null);
  const doneRef = useRef(onDone);
  useEffect(() => {
    doneRef.current = onDone;
  }, [onDone]);

  useEffect(() => {
    try {
      window.sessionStorage.setItem(KEY, 'seen');
    } catch {
      /* storage blocked: it may play again next visit */
    }
    let frame = 0;
    const begin = performance.now();
    const duration = 1150;
    const step = (now) => {
      const t = Math.min(1, (now - begin) / duration);
      // eases in, rushes through the middle and lands softly
      const eased = t < 0.5 ? 4 * t ** 3 : 1 - (-2 * t + 2) ** 3 / 2;
      setCount(Math.round(eased * 100));
      if (t < 1) frame = requestAnimationFrame(step);
      else setLeaving(true);
    };
    frame = requestAnimationFrame(step);
    const skip = () => setLeaving(true);
    window.addEventListener('keydown', skip, { once: true });
    return () => {
      cancelAnimationFrame(frame);
      window.removeEventListener('keydown', skip);
    };
  }, []);

  useEffect(() => {
    if (!leaving) return undefined;
    // the hero starts entering while the curtain is still parting
    const enter = setTimeout(() => {
      if (finished.current) return;
      finished.current = true;
      doneRef.current?.();
    }, 380);
    // a safety net: if the curtain animation never reports its end, still get out of the way
    const gone = setTimeout(() => {
      if (rootRef.current) rootRef.current.style.display = 'none';
    }, 1600);
    return () => {
      clearTimeout(enter);
      clearTimeout(gone);
    };
  }, [leaving]);

  return (
    <div
      ref={rootRef}
      className={leaving ? 'preloader is-leaving' : 'preloader'}
      aria-hidden="true"
      onClick={() => setLeaving(true)}
      onAnimationEnd={(event) => {
        if (event.animationName === 'curtain-up')
          event.currentTarget.style.display = 'none';
      }}
    >
      <div className="pl-panel pl-top" />
      <div className="pl-panel pl-bottom" />
      <div className="pl-inner">
        <span className="pl-word">
          life<b>OS</b>
        </span>
        <span className="pl-count">{String(count).padStart(3, '0')}</span>
        <span className="pl-line">
          <i style={{ transform: `scaleX(${count / 100})` }} />
        </span>
        <span className="pl-note">Notes · Gym · Routines · Money</span>
      </div>
    </div>
  );
}
