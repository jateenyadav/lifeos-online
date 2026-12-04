import { useEffect, useRef, useState } from 'react';
import { sceneColors } from './palettes.js';
import { useMotion, usePalette } from './prefs.js';

/** Where the rings sit: the open space right of the headline (pixels → 0..1 of the canvas). */
const defaultAnchor = (width, height) => {
  const radius = width < 640 ? 105 : Math.min(155, width * 0.22);
  const cx = width - radius * (width < 640 ? 0.55 : 1.02);
  const cy = width < 640 ? radius * 0.75 : radius + 30;
  return { x: cx / width, y: cy / height, radius };
};

/** Phone/tablet layout: the login card comes first, so the scene lives in its corner. */
export const cornerAnchor = (width) => {
  const radius = Math.min(70, width * 0.19);
  return { x: (width - radius * 1.15) / width, y: 0.27, radius };
};

/** True when the sign-in page stacks (login card first). Matches styles.css. */
export function useStacked() {
  const query = '(max-width: 980px)';
  const [stacked, setStacked] = useState(() => {
    try {
      return window.matchMedia?.(query).matches ?? false;
    } catch {
      return false;
    }
  });
  useEffect(() => {
    let list;
    try {
      list = window.matchMedia?.(query);
    } catch {
      list = null;
    }
    if (!list?.addEventListener) return undefined;
    const changed = () => setStacked(list.matches);
    list.addEventListener('change', changed);
    return () => list.removeEventListener('change', changed);
  }, []);
  return stacked;
}

function canUseWebGL() {
  // jsdom and very old browsers have no WebGL; skip the download entirely.
  if (typeof window === 'undefined' || !('WebGLRenderingContext' in window))
    return false;
  try {
    const canvas = document.createElement('canvas');
    return Boolean(canvas.getContext('webgl2') || canvas.getContext('webgl'));
  } catch {
    return false;
  }
}

/**
 * Decorative 3D scene behind the sign-in story. three.js loads as its own chunk.
 * Without WebGL it shows static CSS rings; with reduced motion it renders one still frame.
 */
export default function Scene3D({
  mode,
  anchor = defaultAnchor,
  className = '',
}) {
  const canvas = useRef(null);
  const engine = useRef(null);
  const palette = usePalette();
  const animate = useMotion();
  const [webgl] = useState(canUseWebGL);
  const [failed, setFailed] = useState(false);
  const fallback = !webgl || failed;
  const [ready, setReady] = useState(false);
  const latest = useRef({ palette, mode, animate });
  useEffect(() => {
    latest.current = { palette, mode, animate };
  });

  useEffect(() => {
    if (!webgl) return undefined;
    let alive = true;
    let cleanup = () => {};
    import('./scene3d-engine.js')
      .then(({ createScene }) => {
        if (!alive || !canvas.current) return;
        const now = latest.current;
        const scene = createScene(canvas.current, {
          colors: sceneColors(now.palette, now.mode),
          light: now.mode === 'light',
          animate: now.animate,
          anchor,
        });
        engine.current = scene;
        setReady(true);

        // Stop drawing while the tab is hidden or the scene is scrolled away.
        let visible = true;
        const sync = () => {
          if (document.hidden || !visible || !latest.current.animate)
            scene.pause();
          else scene.resume();
        };
        document.addEventListener('visibilitychange', sync);
        let io;
        if ('IntersectionObserver' in window) {
          io = new IntersectionObserver(([entry]) => {
            visible = entry.isIntersecting;
            sync();
          });
          io.observe(canvas.current);
        }
        cleanup = () => {
          document.removeEventListener('visibilitychange', sync);
          io?.disconnect();
          scene.dispose();
          engine.current = null;
        };
      })
      .catch(() => alive && setFailed(true));
    return () => {
      alive = false;
      cleanup();
    };
    // anchor is a stable module-level function in practice
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    engine.current?.setColors(sceneColors(palette, mode), mode === 'light');
  }, [palette, mode, ready]);

  useEffect(() => {
    engine.current?.setAnimate(animate);
  }, [animate, ready]);

  return (
    <div
      className={`scene3d ${fallback ? 'scene3d--static' : ''} ${ready ? 'is-ready' : ''} ${className}`}
      aria-hidden="true"
    >
      {fallback ? (
        <span className="scene3d-rings">
          <i />
          <i />
          <i />
        </span>
      ) : (
        <canvas ref={canvas} />
      )}
    </div>
  );
}
