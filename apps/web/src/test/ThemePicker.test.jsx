import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { expect, test, vi } from 'vitest';
import ThemePicker, { PaletteChoices } from '../ui/ThemePicker.jsx';
import ThemeToggle from '../ui/ThemeToggle.jsx';
import Scene3D from '../ui/Scene3D.jsx';
import { resetPrefs, useTheme } from '../ui/prefs.js';
import {
  palettes,
  paletteMode,
  sceneColors,
  themeColorFor,
} from '../ui/palettes.js';

function Header() {
  useTheme();
  return (
    <>
      <meta name="theme-color" content="" />
      <ThemePicker />
      <ThemeToggle />
    </>
  );
}

const root = () => document.documentElement;
const saved = () => JSON.parse(localStorage.getItem('lifeos.prefs') || '{}');

test('Midnight + mint is the default and keeps the light/dark toggle', () => {
  render(<Header />);
  expect(root().dataset.palette).toBeUndefined();
  expect(root().dataset.theme).toBe('light');
  expect(
    screen.getByRole('button', { name: /^Colour theme: Midnight \+ mint/ }),
  ).toBeInTheDocument();
  expect(
    screen.getByRole('button', { name: /^Theme: System/ }),
  ).toBeInTheDocument();
});

test('picking a colour theme applies it, fixes its mode and remembers it', async () => {
  const interactions = userEvent.setup();
  render(<Header />);
  await interactions.click(
    screen.getByRole('button', { name: /^Colour theme:/ }),
  );
  const choices = screen.getAllByRole('radio');
  expect(choices).toHaveLength(palettes.length);
  expect(screen.getByRole('radio', { name: /Midnight \+ mint/ })).toBeChecked();

  await interactions.click(screen.getByRole('radio', { name: /Aurora/ }));
  expect(root().dataset.palette).toBe('aurora');
  expect(root().dataset.theme).toBe('dark');
  expect(saved().palette).toBe('aurora');
  expect(
    document.querySelector('meta[name="theme-color"]').getAttribute('content'),
  ).toBe('#050B18');
  // a fixed-mode theme has no light/dark switch
  expect(screen.queryByRole('button', { name: /^Theme:/ })).toBeNull();

  await interactions.click(screen.getByRole('radio', { name: /Monsoon/ }));
  expect(root().dataset.theme).toBe('light');

  await interactions.click(
    screen.getByRole('radio', { name: /Midnight \+ mint/ }),
  );
  expect(root().dataset.palette).toBeUndefined();
  expect(
    screen.getByRole('button', { name: /^Theme: System/ }),
  ).toBeInTheDocument();
});

test('Escape closes the picker and returns focus to its button', async () => {
  const interactions = userEvent.setup();
  render(<Header />);
  const button = screen.getByRole('button', { name: /^Colour theme:/ });
  await interactions.click(button);
  expect(button).toHaveAttribute('aria-expanded', 'true');
  await interactions.keyboard('{Escape}');
  expect(screen.queryByRole('radio')).toBeNull();
  expect(button).toHaveFocus();
});

test('a saved theme is restored and an unknown one falls back to the default', () => {
  localStorage.setItem('lifeos.prefs', JSON.stringify({ palette: 'ember' }));
  resetPrefs();
  const { unmount } = render(<Header />);
  expect(root().dataset.palette).toBe('ember');
  expect(root().dataset.theme).toBe('dark');
  unmount();

  localStorage.setItem(
    'lifeos.prefs',
    JSON.stringify({ palette: 'neon-dream' }),
  );
  resetPrefs();
  render(<Header />);
  expect(root().dataset.palette).toBeUndefined();
});

test('the colour theme still changes when storage is blocked', async () => {
  vi.spyOn(window.localStorage, 'setItem').mockImplementation(() => {
    throw new Error('blocked');
  });
  const interactions = userEvent.setup();
  render(
    <>
      <Header />
      <PaletteChoices />
    </>,
  );
  await interactions.click(screen.getByRole('radio', { name: /Ink/ }));
  expect(root().dataset.palette).toBe('ink');
});

test('palette helpers resolve mode, scene colours and browser colour', () => {
  expect(paletteMode('mint', 'dark')).toBe('dark');
  expect(paletteMode('mint', 'light')).toBe('light');
  expect(paletteMode('ink', 'dark')).toBe('light');
  expect(sceneColors('mint', 'light').a).toBe('#0fa678');
  expect(sceneColors('aurora', 'light').a).toBe('#22d3ee');
  expect(themeColorFor('mint', 'dark')).toBe('#0B1220');
  expect(themeColorFor('unknown', 'light')).toBe('#F5F7FB');
  for (const palette of palettes) {
    expect(palette.swatch).toHaveLength(3);
  }
});

test('without WebGL the 3D scene shows still rings and never loads three.js', () => {
  const { container } = render(<Scene3D mode="dark" />);
  const scene = container.querySelector('.scene3d');
  expect(scene).toHaveClass('scene3d--static');
  expect(scene).toHaveAttribute('aria-hidden', 'true');
  expect(container.querySelector('canvas')).toBeNull();
});
