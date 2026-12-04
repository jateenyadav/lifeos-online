/**
 * Colour themes ("palettes"). Midnight + mint is the original look and still follows
 * the Light / Dark / System setting. Every other palette has one fixed mode, which is
 * written to <html data-theme> so mode-specific CSS keeps working. Tokens: themes.css.
 *
 * `scene` colours feed the 3D sign-in scene (ui/Scene3D.js); they mirror the CSS tokens.
 */
export const palettes = [
  {
    id: 'mint',
    name: 'Midnight + mint',
    blurb: 'The original. Follows light or dark.',
    mode: null,
    swatch: ['#0b1220', '#34d399', '#38bdf8'],
    themeColor: { dark: '#0B1220', light: '#F5F7FB' },
    scene: {
      dark: { a: '#34d399', b: '#38bdf8', c: '#fb7185', fog: '#0b1220' },
      light: { a: '#0fa678', b: '#0284c7', c: '#e5486a', fog: '#f5f7fb' },
    },
  },
  {
    id: 'aurora',
    name: 'Aurora',
    blurb: 'Polar night with cyan light.',
    mode: 'dark',
    swatch: ['#050b18', '#22d3ee', '#f472b6'],
    themeColor: '#050B18',
    scene: { a: '#22d3ee', b: '#4ade80', c: '#f472b6', fog: '#050b18' },
  },
  {
    id: 'monsoon',
    name: 'Monsoon',
    blurb: 'Rain-washed teal, a little mango.',
    mode: 'light',
    swatch: ['#eaf2f0', '#0b6e7f', '#e8833a'],
    themeColor: '#EAF2F0',
    scene: { a: '#0b6e7f', b: '#3fa7a0', c: '#e8833a', fog: '#eaf2f0' },
  },
  {
    id: 'ember',
    name: 'Ember',
    blurb: 'Late-evening coral and gold.',
    mode: 'dark',
    swatch: ['#160d10', '#ff7a59', '#ffc857'],
    themeColor: '#160D10',
    scene: { a: '#ff7a59', b: '#ffc857', c: '#ff4d6d', fog: '#160d10' },
  },
  {
    id: 'ink',
    name: 'Ink',
    blurb: 'Black on white. Nothing extra.',
    mode: 'light',
    swatch: ['#ffffff', '#000000', '#ff3b1f'],
    themeColor: '#FFFFFF',
    scene: { a: '#000000', b: '#5c5c5c', c: '#ff3b1f', fog: '#ffffff' },
  },
];

export const DEFAULT_PALETTE = 'mint';

export const paletteById = (id) =>
  palettes.find((palette) => palette.id === id) ?? palettes[0];

/** The light/dark mode a palette shows, given the resolved Light/Dark setting. */
export const paletteMode = (id, resolvedTheme) =>
  paletteById(id).mode ?? resolvedTheme;

/** Colours for the 3D scene in the current palette + mode. */
export function sceneColors(id, mode) {
  const palette = paletteById(id);
  return palette.mode
    ? palette.scene
    : (palette.scene[mode] ?? palette.scene.dark);
}

export function themeColorFor(id, mode) {
  const palette = paletteById(id);
  return typeof palette.themeColor === 'string'
    ? palette.themeColor
    : palette.themeColor[mode];
}
