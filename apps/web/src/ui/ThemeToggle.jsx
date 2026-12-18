import { Monitor, Moon, Sun } from 'lucide-react';
import { usePalette, useThemeToggle } from './prefs.js';
import { paletteById } from './palettes.js';
import { changeTheme } from './motion/viewTransition.js';

export const themeIcons = { system: Monitor, light: Sun, dark: Moon };
export const themeNames = { system: 'System', light: 'Light', dark: 'Dark' };
const nextTheme = { system: 'light', light: 'dark', dark: 'system' };

/** One button that cycles System → Light → Dark. Every look has both themes. */
export default function ThemeToggle() {
  const [theme, cycle] = useThemeToggle();
  const palette = usePalette();
  // Aurora, Monsoon, Ember and Ink have one fixed mode, so there is nothing to switch.
  if (palette && paletteById(palette).mode) return null;
  const Icon = themeIcons[theme] ?? Monitor;
  return (
    <button
      type="button"
      className="icon-button"
      aria-label={`Theme: ${themeNames[theme]}. Switch to ${themeNames[nextTheme[theme]]}`}
      title={`Theme: ${themeNames[theme]}`}
      onClick={(event) => changeTheme(event, cycle)}
    >
      <Icon size={18} />
    </button>
  );
}
