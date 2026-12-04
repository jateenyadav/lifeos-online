import { afterEach, expect, test, vi } from 'vitest';
import { act, render, screen } from '@testing-library/react';
import Dashboard from '../Dashboard.jsx';
import { appFixture } from './money-fixture.js';
import userEvent from '@testing-library/user-event';
import LookPicker from '../ui/LookPicker.jsx';
import ThemeToggle from '../ui/ThemeToggle.jsx';
import { resetPrefs, useTheme } from '../ui/prefs.js';
import { lookWord, emptyCopy } from '../ui/looks.js';

function Shell() {
  useTheme();
  return (
    <>
      <ThemeToggle />
      <LookPicker />
    </>
  );
}
const startFresh = () => {
  window.localStorage.clear();
  act(() => resetPrefs());
};

test('Beast Mode is the default: data-look is set, the theme follows System, the toggle shows', () => {
  startFresh();
  render(<Shell />);
  expect(document.documentElement.dataset.look).toBe('beast');
  // jsdom has no dark system preference, so System resolves to light.
  expect(document.documentElement.dataset.theme).toBe('light');
  expect(
    screen.getByRole('button', { name: /Theme: System/ }),
  ).toBeInTheDocument();
  expect(screen.getByRole('radio', { name: /Beast Mode/ })).toBeChecked();
});

test('picking a look sets data-look, keeps the theme toggle in every look, and is saved', async () => {
  startFresh();
  const interactions = userEvent.setup();
  render(<Shell />);
  for (const [name, look] of [
    [/Level Up/, 'arcade'],
    [/Classic/, 'classic'],
    [/Beast Mode/, 'beast'],
  ]) {
    await interactions.click(screen.getByRole('radio', { name }));
    expect(document.documentElement.dataset.look).toBe(look);
    expect(screen.getByRole('button', { name: /Theme:/ })).toBeInTheDocument();
    expect(JSON.parse(localStorage.getItem('lifeos.prefs')).look).toBe(look);
  }
});

test.each(['beast', 'arcade'])(
  '%s comes in light and dark: the toggle cycles System, Light, Dark',
  async (look) => {
    localStorage.setItem('lifeos.prefs', JSON.stringify({ look }));
    act(() => resetPrefs());
    const interactions = userEvent.setup();
    render(<Shell />);
    const root = document.documentElement;
    await interactions.click(screen.getByRole('button', { name: /Theme:/ }));
    expect(root.dataset.look).toBe(look);
    expect(root.dataset.theme).toBe('light');
    expect(JSON.parse(localStorage.getItem('lifeos.prefs')).theme).toBe(
      'light',
    );
    await interactions.click(screen.getByRole('button', { name: /Theme:/ }));
    expect(root.dataset.look).toBe(look);
    expect(root.dataset.theme).toBe('dark');
  },
);

test.each([
  ['beast', '#F2F2EC'],
  ['arcade', '#F1ECFF'],
])(
  'a saved %s + light choice sets data-look, data-theme and the browser colour',
  (look, colour) => {
    const meta = document.createElement('meta');
    meta.name = 'theme-color';
    document.head.append(meta);
    localStorage.setItem(
      'lifeos.prefs',
      JSON.stringify({ look, theme: 'light' }),
    );
    act(() => resetPrefs());
    render(<Shell />);
    expect(document.documentElement.dataset.look).toBe(look);
    expect(document.documentElement.dataset.theme).toBe('light');
    expect(meta.getAttribute('content')).toBe(colour);
    meta.remove();
  },
);

test('a saved dark choice keeps Beast Mode dark', () => {
  localStorage.setItem(
    'lifeos.prefs',
    JSON.stringify({ look: 'beast', theme: 'dark' }),
  );
  act(() => resetPrefs());
  render(<Shell />);
  expect(document.documentElement.dataset.theme).toBe('dark');
});

test('a saved look survives a reload; an unknown value falls back to Beast Mode', () => {
  localStorage.setItem('lifeos.prefs', JSON.stringify({ look: 'arcade' }));
  act(() => resetPrefs());
  const { unmount } = render(<Shell />);
  expect(document.documentElement.dataset.look).toBe('arcade');
  unmount();
  localStorage.setItem('lifeos.prefs', JSON.stringify({ look: 'neon' }));
  act(() => resetPrefs());
  render(<Shell />);
  expect(document.documentElement.dataset.look).toBe('beast');
});

test('Classic keeps its own light theme choice', () => {
  localStorage.setItem(
    'lifeos.prefs',
    JSON.stringify({ look: 'classic', theme: 'light' }),
  );
  act(() => resetPrefs());
  render(<Shell />);
  expect(document.documentElement.dataset.theme).toBe('light');
});

test('look words: each look has its copy, Classic keeps the fallback', () => {
  expect(lookWord('beast', 'submit', 'Sign in')).toBe("LET'S GO");
  expect(lookWord('arcade', 'submit', 'Sign in')).toBe('PRESS START');
  expect(lookWord('classic', 'submit', 'Sign in')).toBe('Sign in');
  expect(lookWord('beast', 'streak')(3)).toBe("3 WK STREAK. DON'T BREAK IT.");
  expect(lookWord('arcade', 'streak')(3)).toBe('×3 WEEK COMBO');
  expect(emptyCopy('beast', 'No steps yet', 'Connect.').title).toBe(
    'NOTHING YET. FIX THAT.',
  );
  expect(emptyCopy('arcade', 'No steps yet').title).toBe(
    'NO SAVE DATA. START A NEW GAME.',
  );
  expect(emptyCopy('classic', 'No steps yet', 'Connect.')).toEqual({
    title: 'No steps yet',
    detail: 'Connect.',
  });
});

afterEach(() => {
  vi.restoreAllMocks();
  vi.unstubAllGlobals();
});

test.each([
  [
    'beast',
    /Today, LifeOS:\s*DAY 1/,
    'Hey LifeOS. Pick one thing and do it now.',
  ],
  [
    'arcade',
    /Today, LifeOS:\s*LVL 1 ROOKIE/,
    'PLAYER: LIFEOS. Pick a quest, any quest.',
  ],
])(
  'Today shows the %s header with the rank and the look picker',
  async (look, heading, line) => {
    window.history.replaceState({}, '', '/');
    vi.stubGlobal('scrollTo', vi.fn());
    vi.stubGlobal('fetch', appFixture().fetch);
    localStorage.setItem('lifeos.prefs', JSON.stringify({ look }));
    act(() => resetPrefs());
    render(
      <Dashboard
        user={{ id: 'u-look', name: 'LifeOS Learner', email: 'a@b.c' }}
        busy={false}
        error=""
        onLogout={vi.fn()}
      />,
    );
    expect(await screen.findByRole('heading', { name: heading })).toBeVisible();
    expect(screen.getByText(line)).toBeInTheDocument();
    expect(
      screen.getByRole('button', { name: /Change look/ }),
    ).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /Theme:/ })).toBeInTheDocument();
  },
);
