import { useEffect, useRef } from 'react';

/**
 * A custom cursor for mouse users: a small dot that sticks to the pointer and a ring
 * that follows a little behind, grows over links and buttons and shows a word over
 * anything with data-cursor="…". The normal cursor stays over text fields.
 * Not shown on touch screens or with motion off.
 */
export default function Cursor() {
  const dot = useRef(null);
  const ring = useRef(null);

  useEffect(() => {
    if (
      typeof window.matchMedia !== 'function' ||
      !window.matchMedia('(pointer: fine)').matches
    )
      return undefined;
    const root = document.documentElement;
    root.classList.add('has-cursor');
    const pos = { x: -100, y: -100 };
    const lag = { x: -100, y: -100 };
    let frame = 0;
    let shown = false;

    const move = (event) => {
      pos.x = event.clientX;
      pos.y = event.clientY;
      if (!shown) {
        shown = true;
        lag.x = pos.x;
        lag.y = pos.y;
        ring.current?.classList.add('is-on');
        dot.current?.classList.add('is-on');
      }
      const target = event.target.closest?.(
        'a, button, [role="button"], input, textarea, select, label, [data-cursor]',
      );
      const field = target?.matches?.('input, textarea, select');
      const label = target?.getAttribute?.('data-cursor') || '';
      ring.current?.classList.toggle('is-hover', Boolean(target) && !field);
      ring.current?.classList.toggle('is-field', Boolean(field));
      dot.current?.classList.toggle('is-field', Boolean(field));
      if (ring.current) ring.current.dataset.label = label;
    };
    const leave = () => {
      shown = false;
      ring.current?.classList.remove('is-on');
      dot.current?.classList.remove('is-on');
    };
    const down = () => ring.current?.classList.add('is-down');
    const up = () => ring.current?.classList.remove('is-down');

    const loop = () => {
      lag.x += (pos.x - lag.x) * 0.18;
      lag.y += (pos.y - lag.y) * 0.18;
      if (dot.current)
        dot.current.style.transform = `translate3d(${pos.x}px, ${pos.y}px, 0)`;
      if (ring.current)
        ring.current.style.transform = `translate3d(${lag.x}px, ${lag.y}px, 0)`;
      frame = requestAnimationFrame(loop);
    };
    frame = requestAnimationFrame(loop);
    window.addEventListener('pointermove', move, { passive: true });
    document.addEventListener('pointerleave', leave);
    window.addEventListener('pointerdown', down);
    window.addEventListener('pointerup', up);
    return () => {
      cancelAnimationFrame(frame);
      root.classList.remove('has-cursor');
      window.removeEventListener('pointermove', move);
      document.removeEventListener('pointerleave', leave);
      window.removeEventListener('pointerdown', down);
      window.removeEventListener('pointerup', up);
    };
  }, []);

  return (
    <>
      <span className="cursor-ring" ref={ring} aria-hidden="true" />
      <span className="cursor-dot" ref={dot} aria-hidden="true" />
    </>
  );
}
