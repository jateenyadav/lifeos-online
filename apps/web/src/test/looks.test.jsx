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

test('Beast Mode is the default: data-look is set, dark only, no theme toggle', () => {
  startFresh();
  render(<Shell />);
  expect(document.documentElement.dataset.look).toBe('beast');
  expect(document.documentElement.dataset.theme).toBe('dark');
  expect(screen.queryByRole('button', { name: /Theme:/ })).toBeNull();
  expect(screen.getByRole('radio', { name: /Beast Mode/ })).toBeChecked();
});

test('picking a look sets data-look, keeps the theme toggle only in Classic, and is saved', async () => {
  startFresh();
  const interactions = userEvent.setup();
  render(<Shell />);
  await interactions.click(screen.getByRole('radio', { name: /Level Up/ }));
  expect(document.documentElement.dataset.look).toBe('arcade');
  expect(document.documentElement.dataset.theme).toBe('dark');
  expect(screen.queryByRole('button', { name: /Theme:/ })).toBeNull();
  expect(JSON.parse(localStorage.getItem('lifeos.prefs')).look).toBe('arcade');

  await interactions.click(screen.getByRole('radio', { name: /Classic/ }));
  expect(document.documentElement.dataset.look).toBe('classic');
  expect(screen.getByRole('button', { name: /Theme:/ })).toBeInTheDocument();
  expect(JSON.parse(localStorage.getItem('lifeos.prefs')).look).toBe('classic');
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
    expect(screen.queryByRole('button', { name: /Theme:/ })).toBeNull();
  },
);
