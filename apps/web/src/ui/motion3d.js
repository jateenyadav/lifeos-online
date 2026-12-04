import { useEffect, useLayoutEffect } from 'react';

// gsap is fetched on demand (preloadMotion) so it stays out of the sign-in bundle.
let gsap = null;
let loading = null;
export function preloadMotion() {
  loading ??= import('gsap')
    .then((module) => {
      gsap = module.gsap;
    })
    .catch(() => {
      loading = null;
    });
  return loading;
}

const TILT_CARDS = '.space-stat, .quick-space';

function finePointer() {
  try {
    return Boolean(
      window.matchMedia?.('(hover: hover) and (pointer: fine)').matches,
    );
  } catch {
    return false;
  }
}

/**
 * Cards inside `rootRef` lean toward a mouse pointer (a few degrees) with a soft light
 * under it. Mouse only: touch scrolling is never affected. CSS lives in themes.css.
 */
export function useTilt(rootRef, enabled, selector = TILT_CARDS) {
  useEffect(() => {
    const root = rootRef.current;
    if (!root || !enabled) return undefined;
    if (!finePointer()) return undefined;

    let card = null;
    let last = null;
    let frame = 0;
    const reset = (element) => {
      delete element.dataset.tilting;
      ['--tilt-x', '--tilt-y', '--mx', '--my'].forEach((name) =>
        element.style.removeProperty(name),
      );
    };
    const apply = () => {
      frame = 0;
      if (!card || !last) return;
      const rect = card.getBoundingClientRect();
      const px = Math.min(
        1,
        Math.max(0, (last.clientX - rect.left) / rect.width),
      );
      const py = Math.min(
        1,
        Math.max(0, (last.clientY - rect.top) / rect.height),
      );
      // bigger cards lean less
      const strength = rect.width > 420 ? 3 : 7;
      card.dataset.tilting = '';
      card.style.setProperty(
        '--tilt-x',
        `${((0.5 - py) * strength).toFixed(2)}deg`,
      );
      card.style.setProperty(
        '--tilt-y',
        `${((px - 0.5) * strength).toFixed(2)}deg`,
      );
      card.style.setProperty('--mx', `${(px * 100).toFixed(1)}%`);
      card.style.setProperty('--my', `${(py * 100).toFixed(1)}%`);
    };
    const move = (event) => {
      if (event.pointerType !== 'mouse') return;
      const next = event.target.closest?.(selector);
      if (next !== card) {
        if (card) reset(card);
        card = next && root.contains(next) ? next : null;
      }
      if (!card) return;
      last = event;
      if (!frame) frame = requestAnimationFrame(apply);
    };
    const leave = () => {
      if (card) reset(card);
      card = null;
    };
    root.addEventListener('pointermove', move, { passive: true });
    root.addEventListener('pointerleave', leave);
    return () => {
      root.removeEventListener('pointermove', move);
      root.removeEventListener('pointerleave', leave);
      cancelAnimationFrame(frame);
      leave();
    };
  }, [rootRef, enabled, selector]);
}

let todayPlayed = false;
/** Test helper: let the entrance play again. */
export function resetEntrance() {
  todayPlayed = false;
}

/**
 * The one orchestrated moment inside the app: the first time Today shows after sign-in,
 * the hero swings up, Lumi pops in, and the cards rise in a short 3D wave.
 * Runs before paint (no flash) and only once per visit. Call preloadMotion() first.
 */
export function useTodayEntrance(enabled) {
  useLayoutEffect(() => {
    // if gsap is not here yet the page simply appears without the entrance
    if (!enabled || todayPlayed || !gsap) return undefined;
    const root = document.querySelector('.workspace-content');
    if (!root?.querySelector('.today-hero')) return undefined;
    const context = gsap.context(() => {
      const timeline = gsap.timeline({
        defaults: { ease: 'expo.out', duration: 0.8 },
        // marked done only when it finishes (React StrictMode mounts twice in dev)
        onComplete: () => {
          todayPlayed = true;
        },
      });
      timeline
        .from('.today-hero', {
          opacity: 0,
          y: 26,
          rotateX: -9,
          transformPerspective: 1100,
          transformOrigin: '50% 0%',
          clearProps: 'all',
        })
        .from(
          '.lumi-card',
          {
            opacity: 0,
            scale: 0.86,
            rotateY: -24,
            transformPerspective: 700,
            ease: 'back.out(1.6)',
            clearProps: 'all',
          },
          0.15,
        )
        .from(
          '.space-stats > *',
          {
            opacity: 0,
            y: 30,
            rotateX: -16,
            transformPerspective: 900,
            transformOrigin: '50% 100%',
            stagger: 0.08,
            clearProps: 'all',
          },
          0.2,
        )
        .from(
          '.quick-space',
          {
            opacity: 0,
            y: 22,
            rotateY: -12,
            transformPerspective: 900,
            stagger: 0.06,
            duration: 0.7,
            clearProps: 'all',
          },
          0.34,
        );
    }, root);
    return () => context.revert();
  }, [enabled]);
}
