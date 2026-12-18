import { useEffect, useRef, useState } from 'react';
import { useLook, usePalette } from '../ui/prefs.js';

const SPACES = ['today', 'notes', 'workouts', 'routines', 'money'];

function canUseWebGL() {
  // jsdom and very old browsers have no WebGL; skip the three.js download entirely.
  if (typeof window === 'undefined' || !('WebGLRenderingContext' in window))
    return false;
  try {
    const canvas = document.createElement('canvas');
    return Boolean(canvas.getContext('webgl2') || canvas.getContext('webgl'));
  } catch {
    return false;
  }
}

/** The five space colours from the live theme, so the scene follows the theme picker. */
function readColors() {
  const root = document.documentElement;
  const style = getComputedStyle(root);
  // Beast Mode paints every space lime; alternate lime, hot orange and white instead.
  if (root.dataset.look === 'beast')
    return ['primary', 'accent', 'text', 'primary', 'accent'].map(
      (name) => style.getPropertyValue(`--${name}`).trim() || '#d4ff00',
    );
  return SPACES.map(
    (id) => style.getPropertyValue(`--space-${id}`).trim() || '#d4f87a',
  );
}

/** Desktop: right of the headline. Phone: centred, behind the top of the page. */
const heroAnchor = (width, height) => {
  if (width < 900) {
    const radius = Math.min(width * 0.46, height * 0.3);
    return { x: 0.5, y: 0.3, radius };
  }
  const radius = Math.min(height * 0.38, width * 0.24);
  return { x: 0.7, y: 0.5, radius };
};

/**
 * The hero's WebGL piece: five rings (one per space) fill like progress rings while
 * a cloud of dust gathers into a slowly turning disc. three.js loads as its own chunk.
 * Without WebGL it shows a still CSS version; with motion off it renders one finished frame.
 * `progressRef` holds 0..1 for how far the hero has scrolled off (written by the page).
 */
export default function HeroScene({ mode, moving, progressRef }) {
  const canvasRef = useRef(null);
  const engineRef = useRef(null);
  const palette = usePalette();
  const look = useLook();
  const [webgl] = useState(canUseWebGL);
  const [ready, setReady] = useState(false);

  useEffect(() => {
    if (!webgl) return undefined;
    let cancelled = false;
    let engine = null;
    let observer = null;
    let tick = 0;
    import('./hero-engine.js')
      .then(({ createHeroScene }) => {
        if (cancelled || !canvasRef.current) return;
        engine = createHeroScene(canvasRef.current, {
          colors: readColors(),
          light: document.documentElement.dataset.theme === 'light',
          animate: moving,
          anchor: heroAnchor,
        });
        engineRef.current = engine;
        setReady(true);
        // Stop drawing while the hero is off screen.
        observer = new IntersectionObserver(([entry]) => {
          if (entry.isIntersecting) engine.resume();
          else engine.pause();
        });
        observer.observe(canvasRef.current);
        const follow = () => {
          engine.setProgress(progressRef?.current ?? 0);
          tick = requestAnimationFrame(follow);
        };
        if (moving) tick = requestAnimationFrame(follow);
      })
      .catch(() => {
        /* The chunk failed to load: the CSS fallback below stays. */
      });
    return () => {
      cancelled = true;
      cancelAnimationFrame(tick);
      observer?.disconnect();
      engine?.dispose();
      engineRef.current = null;
    };
    // The engine is built once; colours and motion are pushed in below.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [webgl]);

  useEffect(() => {
    engineRef.current?.setAnimate(moving);
  }, [moving]);

  useEffect(() => {
    // Wait a frame so the new theme's CSS variables are on <html>.
    const frame = requestAnimationFrame(() =>
      engineRef.current?.setColors(readColors(), mode === 'light'),
    );
    return () => cancelAnimationFrame(frame);
  }, [mode, palette, look, ready]);

  return (
    <div
      className={`hero-scene${webgl ? '' : ' hero-scene--static'}${ready ? ' is-ready' : ''}`}
      aria-hidden="true"
    >
      {webgl ? (
        <canvas ref={canvasRef} />
      ) : (
        <div className="hero-scene-still">
          {SPACES.map((id) => (
            <i key={id} data-space={id} />
          ))}
        </div>
      )}
    </div>
  );
}
