import { Monitor, Moon, Sun } from 'lucide-react';
import { usePalette, useThemeToggle } from './prefs.js';
import { paletteById } from './palettes.js';

export const themeIcons = { system: Monitor, light: Sun, dark: Moon };
export const themeNames = { system: 'System', light: 'Light', dark: 'Dark' };
const nextTheme = { system: 'light', light: 'dark', dark: 'system' };

/** One button that cycles System → Light → Dark. Hidden for colour themes with a fixed mode. */
export default function ThemeToggle() {
  const [theme, cycle] = useThemeToggle();
  const palette = usePalette();
  if (paletteById(palette).mode) return null;
  const Icon = themeIcons[theme] ?? Monitor;
  return (
    <button
      type="button"
      className="icon-button"
      aria-label={`Theme: ${themeNames[theme]}. Switch to ${themeNames[nextTheme[theme]]}`}
      title={`Theme: ${themeNames[theme]}`}
      onClick={cycle}
    >
      <Icon size={18} />
    </button>
  );
}
