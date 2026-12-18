import { useCallback, useEffect, useState, useSyncExternalStore } from 'react';
import {
  DEFAULT_PALETTE,
  paletteById,
  paletteMode,
  themeColorFor,
} from './palettes.js';

/** Small per-device preferences. Storage can be blocked (private mode), so every access is guarded. */
const KEY = 'lifeos.prefs';
export const LOOKS = ['beast', 'arcade', 'classic'];
const defaults = {
  look: 'beast', // 'beast' | 'arcade' | 'classic'
  palette: DEFAULT_PALETTE, // Classic's colour theme, see palettes.js
  theme: 'system', // 'system' | 'light' | 'dark', for every look
  lumi: true,
  motion: true,
  sidebarCollapsed: false,
  avatar: null, // 0..7 colour pair, used when the profile has none
};

function read() {
  try {
    const value = JSON.parse(window.localStorage.getItem(KEY) || '{}');
    return {
      ...defaults,
      ...(value && typeof value === 'object' ? value : {}),
    };
  } catch {
    return { ...defaults };
  }
}
let current = typeof window === 'undefined' ? { ...defaults } : read();
const listeners = new Set();

export function setPref(key, value) {
  current = { ...current, [key]: value };
  try {
    window.localStorage.setItem(KEY, JSON.stringify(current));
  } catch {
    /* Storage blocked: keep the choice for this visit only. */
  }
  listeners.forEach((listener) => listener());
}
/** Test helper: forget everything and read storage again. */
export function resetPrefs() {
  current = read();
  listeners.forEach((listener) => listener());
}

const subscribe = (listener) => {
  listeners.add(listener);
  return () => listeners.delete(listener);
};
export function usePrefs() {
  const prefs = useSyncExternalStore(subscribe, () => current);
  return [prefs, setPref];
}

function systemDark() {
  try {
    return window.matchMedia?.('(prefers-color-scheme: dark)').matches ?? false;
  } catch {
    return false;
  }
}
export function systemReducedMotion() {
  try {
    return (
      window.matchMedia?.('(prefers-reduced-motion: reduce)').matches ?? false
    );
  } catch {
    return false;
  }
}

export const lookOf = (prefs) =>
  LOOKS.includes(prefs?.look) ? prefs.look : defaults.look;
/** The active look: 'beast' | 'arcade' | 'classic'. */
export function useLook() {
  const [prefs] = usePrefs();
  return lookOf(prefs);
}
/** Browser bar colour per look and theme (docs/design/LOOKS.md §1, §1b). */
const themeColors = {
  beast: { dark: '#0B0B0B', light: '#F2F2EC' },
  arcade: { dark: '#140C2B', light: '#F1ECFF' },
  classic: { dark: '#0B1220', light: '#F5F7FB' },
};
const resolveTheme = (theme, dark) =>
  theme === 'light' || theme === 'dark' ? theme : dark ? 'dark' : 'light';
/** Classic's colour theme, or null for the other looks and for Midnight + mint. */
const paletteOf = (prefs, look) => {
  if (look !== 'classic') return null;
  const id = paletteById(prefs?.palette).id;
  return id === DEFAULT_PALETTE ? null : id;
};
const writePalette = (root, palette) => {
  if (palette) root.dataset.palette = palette;
  else delete root.dataset.palette;
};
/** Sets <html data-look data-theme> right away (before React renders) so the first paint is right. */
export function applyLookEarly() {
  try {
    const root = document.documentElement;
    const look = lookOf(current);
    const palette = paletteOf(current, look);
    root.dataset.look = look;
    writePalette(root, palette);
    root.dataset.theme = paletteMode(
      palette ?? DEFAULT_PALETTE,
      resolveTheme(current.theme, systemDark()),
    );
  } catch {
    /* no document */
  }
}

/** Applies the chosen look and theme to <html data-look data-theme> and returns the resolved theme. */
export function useTheme() {
  const [prefs] = usePrefs();
  const look = lookOf(prefs);
  const [dark, setDark] = useState(systemDark);
  useEffect(() => {
    let query;
    try {
      query = window.matchMedia?.('(prefers-color-scheme: dark)');
    } catch {
      query = null;
    }
    if (!query?.addEventListener) return undefined;
    const changed = () => setDark(query.matches);
    query.addEventListener('change', changed);
    return () => query.removeEventListener('change', changed);
  }, []);
  const palette = paletteOf(prefs, look);
  // Aurora, Monsoon, Ember and Ink have one fixed mode.
  const resolved = paletteMode(
    palette ?? DEFAULT_PALETTE,
    resolveTheme(prefs.theme, dark),
  );
  useEffect(() => {
    const root = document.documentElement;
    root.dataset.look = look;
    writePalette(root, palette);
    root.dataset.theme = resolved;
    root.dataset.motion = prefs.motion ? 'on' : 'off';
    document
      .querySelector('meta[name="theme-color"]')
      ?.setAttribute(
        'content',
        palette ? themeColorFor(palette, resolved) : themeColors[look][resolved],
      );
  }, [look, palette, resolved, prefs.motion]);
  return resolved;
}

/** Non-hook check for event handlers: the user's setting and the OS setting both allow motion. */
export function motionAllowed() {
  return current.motion !== false && !systemReducedMotion();
}

/** True when animation should run: the user's setting and the OS setting both allow it. */
export function useMotion() {
  const [prefs] = usePrefs();
  const [reduced, setReduced] = useState(systemReducedMotion);
  useEffect(() => {
    let query;
    try {
      query = window.matchMedia?.('(prefers-reduced-motion: reduce)');
    } catch {
      query = null;
    }
    if (!query?.addEventListener) return undefined;
    const changed = () => setReduced(query.matches);
    query.addEventListener('change', changed);
    return () => query.removeEventListener('change', changed);
  }, []);
  return prefs.motion && !reduced;
}

/** Cycles system → light → dark. */
const nextTheme = { system: 'light', light: 'dark', dark: 'system' };
export function useThemeToggle() {
  const [prefs, set] = usePrefs();
  const cycle = useCallback(
    () => set('theme', nextTheme[prefs.theme] ?? 'system'),
    [prefs.theme, set],
  );
  return [prefs.theme, cycle];
}

/** Classic's colour theme id, or null in Beast Mode, Level Up and Midnight + mint. */
export function usePalette() {
  const [prefs] = usePrefs();
  return paletteOf(prefs, lookOf(prefs));
}
/** True for the loud looks (Beast Mode and Level Up). */
export const isLoud = (look) => look === 'beast' || look === 'arcade';
