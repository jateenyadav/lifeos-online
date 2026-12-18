import { useLayoutEffect } from 'react';

/** The pieces of a space that rise in, in reading order. */
const PIECES = [
  '.space-heading',
  '.page-head',
  '.space-stat',
  '.activity-strip',
  '.daily-progress',
  '.space-toolbar',
  '.tabs',
  '.note-card',
  '.workout-record',
  '.routine-record',
  '.unscheduled-list',
  '.space-empty',
  '.card:not(.card .card)',
].join(',');

/** Spaces that keep their own entrance (Today) or their exact main design (Gym). */
const SKIP = new Set(['today', 'gym', 'ai']);

/**
 * Card reveals for the inner spaces. Every piece starts as `data-rv=""` and turns
 * `data-rv="in"` the first time it scrolls into view; pieces that arrive together
 * get a stagger index (`--rv-i`). The CSS in spaces.css does the movement, per look.
 * A data attribute is used (not a class) so React re-renders never reset it.
 * Does nothing with motion off or where IntersectionObserver is missing, so every
 * piece simply stays visible.
 */
export function useSpaceReveal(rootRef, space, enabled) {
  useLayoutEffect(() => {
    const root = rootRef.current;
    if (
      !enabled ||
      !root ||
      SKIP.has(space) ||
      typeof IntersectionObserver !== 'function' ||
      typeof MutationObserver !== 'function'
    )
      return undefined;

    const observer = new IntersectionObserver(
      (entries) => {
        let index = 0;
        for (const entry of entries) {
          if (!entry.isIntersecting) continue;
          entry.target.style.setProperty('--rv-i', String(Math.min(index, 8)));
          entry.target.setAttribute('data-rv', 'in');
          observer.unobserve(entry.target);
          index += 1;
        }
      },
      { threshold: 0.08, rootMargin: '0px 0px -4% 0px' },
    );
    const seen = new WeakSet();
    const scan = () => {
      root.querySelectorAll(PIECES).forEach((element) => {
        if (seen.has(element)) return;
        seen.add(element);
        element.setAttribute('data-rv', '');
        observer.observe(element);
      });
    };
    scan();
    const watcher = new MutationObserver(scan);
    watcher.observe(root, { childList: true, subtree: true });
    // a safety net: anything still waiting after a while is shown anyway
    const fallback = setTimeout(() => {
      root.querySelectorAll('[data-rv=""]').forEach((element) => {
        const box = element.getBoundingClientRect();
        if (box.top < window.innerHeight) element.setAttribute('data-rv', 'in');
      });
    }, 2500);
    return () => {
      clearTimeout(fallback);
      watcher.disconnect();
      observer.disconnect();
      root.querySelectorAll('[data-rv]').forEach((element) => {
        element.removeAttribute('data-rv');
        element.style.removeProperty('--rv-i');
      });
    };
  }, [rootRef, space, enabled]);
}
