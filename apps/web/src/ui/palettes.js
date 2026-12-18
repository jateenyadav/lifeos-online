/**
 * Colour themes ("palettes") for the calm look (data-look="classic"). They sit in the
 * look picker next to Beast Mode and Level Up. Midnight + mint is Classic itself
 * (tokens.css, no data-palette). Carbon + lime follows the Light / Dark setting too;
 * Aurora, Monsoon, Ember and Ink each have one fixed mode, written to <html data-theme>.
 * Tokens: looks/palettes.css.
 *
 * `scene` colours mirror the CSS tokens for anything drawn outside CSS.
 */
export const palettes = [
  {
    id: 'mint',
    name: 'Midnight + mint',
    blurb: 'The calm midnight and mint look. Light or dark.',
    mode: null,
    swatch: ['#0b1220', '#34d399', '#38bdf8'],
    themeColor: { dark: '#0B1220', light: '#F5F7FB' },
    scene: {
      dark: { a: '#34d399', b: '#38bdf8', c: '#fb7185', fog: '#0b1220' },
      light: { a: '#0fa678', b: '#0284c7', c: '#e5486a', fog: '#f5f7fb' },
    },
  },
  {
    id: 'carbon',
    name: 'Carbon + lime',
    blurb: 'Near-black and one bright lime. Light or dark.',
    mode: null,
    swatch: ['#0b0c0b', '#d4f87a', '#ff7a59'],
    themeColor: { dark: '#0B0C0B', light: '#F6F7F2' },
    scene: {
      dark: { a: '#d4f87a', b: '#7cc7ff', c: '#ff7a59', fog: '#0b0c0b' },
      light: { a: '#4d7c0f', b: '#0369a1', c: '#d9480f', fog: '#f6f7f2' },
    },
  },
  {
    id: 'aurora',
    name: 'Aurora',
    blurb: 'Polar night under green, cyan and pink light.',
    mode: 'dark',
    swatch: ['#030914', '#4ade80', '#22d3ee'],
    themeColor: '#030914',
    scene: { a: '#22d3ee', b: '#4ade80', c: '#f472b6', fog: '#030914' },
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
