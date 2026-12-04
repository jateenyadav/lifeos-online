import * as matchers from '@testing-library/jest-dom/matchers';
import { afterEach, beforeEach, expect } from 'vitest';
import { cleanup } from '@testing-library/react';
import { resetPrefs } from '../ui/prefs.js';
import { forgetGymStores } from '../gym/sync.js';
import { resetLibrary } from '../gym/library.js';

expect.extend(matchers);

// Node's own experimental localStorage can shadow jsdom's; use a small in-memory one.
class MemoryStorage {
  #map = new Map();
  getItem(key) {
    return this.#map.has(key) ? this.#map.get(key) : null;
  }
  setItem(key, value) {
    this.#map.set(key, String(value));
  }
  removeItem(key) {
    this.#map.delete(key);
  }
  clear() {
    this.#map.clear();
  }
  key(index) {
    return [...this.#map.keys()][index] ?? null;
  }
  get length() {
    return this.#map.size;
  }
}
Object.defineProperty(window, 'localStorage', {
  value: new MemoryStorage(),
  configurable: true,
});

// jsdom has no matchMedia. Report "reduce motion" so count-ups show final numbers at once.
// The older tests describe the Classic look, so each test starts in Classic unless it
// clears storage itself (test/looks.test.jsx covers Beast Mode and Level Up).
beforeEach(() => {
  window.localStorage.setItem(
    'lifeos.prefs',
    JSON.stringify({ look: 'classic' }),
  );
  resetPrefs();
  window.matchMedia = (query) => ({
    matches: query.includes('prefers-reduced-motion'),
    media: query,
    addEventListener() {},
    removeEventListener() {},
  });
});
afterEach(() => {
  cleanup();
  forgetGymStores();
  resetLibrary();
  try {
    window.localStorage.clear();
  } catch {
    /* ignore */
  }
  resetPrefs();
  delete document.documentElement.dataset.theme;
  delete document.documentElement.dataset.look;
});
