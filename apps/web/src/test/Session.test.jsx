import {
  act,
  fireEvent,
  render,
  screen,
  waitFor,
} from '@testing-library/react';
import { afterEach, beforeEach, expect, test, vi } from 'vitest';
import App from '../App.jsx';
import AllowApp from '../connect/AllowApp.jsx';

/** A phone-like memory: the test browser has none of its own. */
function memory() {
  const values = new Map();
  return {
    getItem: (name) => values.get(name) ?? null,
    setItem: (name, value) => values.set(name, String(value)),
    removeItem: (name) => values.delete(name),
  };
}
const user = {
  id: 'user-1',
  name: 'LifeOS Learner',
  email: 'demo@lifeos.local',
  provider: 'password',
};
const json = (body, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
const id = 'r'.repeat(43);
let me;
let calls;

beforeEach(() => {
  window.history.replaceState({}, '', '/');
  vi.stubGlobal('localStorage', memory());
  vi.stubGlobal('sessionStorage', memory());
  vi.stubGlobal('scrollTo', vi.fn());
  vi.stubEnv('VITE_GOOGLE_CLIENT_ID', '');
  me = () => json({ user });
  calls = [];
  vi.stubGlobal(
    'fetch',
    vi.fn(async (path, init) => {
      calls.push([init?.method ?? 'GET', path, init?.body]);
      if (path === '/api/auth/me') return me();
      if (path === '/api/auth/login') return json({ user });
      if (path === `/api/connect/requests/${id}`)
        return init.method === 'POST'
          ? json({ redirectTo: 'https://agent.meta.ai/back?code=1' })
          : json({ name: 'Muse', host: 'agent.meta.ai' });
      if (path === '/api/workspaces')
        return json({ notes: [], workouts: [], routines: [] });
      if (path === '/api/gym/sync')
        return json({ cursor: 0, more: false, changes: [] });
      return json({});
    }),
  );
});
afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
});
const signInPage = () => screen.queryByLabelText('Your ID or email');

test('a signed-in person never sees the sign-in page while the server wakes', async () => {
  localStorage.setItem('lifeos.signedIn', '1');
  vi.useFakeTimers({ shouldAdvanceTime: true });
  me = () => new Response('Gateway Timeout', { status: 504 });
  render(<App />);
  expect(signInPage()).toBeNull();
  await act(() => vi.advanceTimersByTimeAsync(6000));
  expect(screen.getByRole('status')).toHaveTextContent(/still signed in/);
  // No network, a broken answer, a busy server: still not "signed out".
  me = () => Promise.reject(new TypeError('offline'));
  await act(() => vi.advanceTimersByTimeAsync(60000));
  me = () => json({ message: 'Something went wrong.' }, 500);
  await act(() => vi.advanceTimersByTimeAsync(60000));
  expect(signInPage()).toBeNull();
  expect(localStorage.getItem('lifeos.signedIn')).toBe('1');
  me = () => json({ user });
  await act(() => vi.advanceTimersByTimeAsync(4000));
  expect(
    await screen.findByRole('navigation', { name: 'Workspaces' }),
  ).toBeInTheDocument();
});

test('only a clear no signs out, and it says so', async () => {
  localStorage.setItem('lifeos.signedIn', '1');
  me = () => json({ message: 'Your session has expired.' }, 401);
  render(<App />);
  expect(await screen.findByRole('alert')).toHaveTextContent(
    'Your sign-in has ended',
  );
  expect(signInPage()).toBeInTheDocument();
  expect(localStorage.getItem('lifeos.signedIn')).toBeNull();
});

test('a first visit still shows the sign-in page at once', async () => {
  me = () => new Promise(() => {});
  render(<App />);
  expect(signInPage()).toBeInTheDocument();
});

test('the waiting screen has a way to the sign-in page', async () => {
  localStorage.setItem('lifeos.signedIn', '1');
  vi.useFakeTimers({ shouldAdvanceTime: true });
  me = () => new Response('', { status: 504 });
  render(<App />);
  await act(() => vi.advanceTimersByTimeAsync(6000));
  fireEvent.click(screen.getByRole('button', { name: /sign-in page/ }));
  expect(signInPage()).toBeInTheDocument();
});

test('an AI app’s link: sign in first, then Allow, then back to the app', async () => {
  window.history.replaceState({}, '', `/?connect=${id}`);
  me = () => json({ message: 'Please sign in.' }, 401);
  render(<App />);
  expect(window.location.search).toBe('');
  expect(screen.getByText(/Sign in to your own LifeOS account/)).toBeVisible();
  expect(screen.queryByRole('button', { name: /demo/i })).toBeNull();
  fireEvent.change(signInPage(), { target: { value: 'demo' } });
  fireEvent.change(screen.getByLabelText('Password', { exact: true }), {
    target: { value: 'a-password' },
  });
  await waitFor(() =>
    expect(screen.getByRole('button', { name: 'Sign in' })).toBeEnabled(),
  );
  fireEvent.click(screen.getByRole('button', { name: 'Sign in' }));
  expect(
    await screen.findByRole('heading', {
      name: 'Muse wants to connect to LifeOS',
    }),
  ).toBeInTheDocument();
  expect(screen.getByText(user.email)).toBeInTheDocument();
});

test('Allow sends the choice and goes back; No goes back too', async () => {
  const leave = vi.fn();
  const view = render(<AllowApp id={id} user={user} leave={leave} />);
  fireEvent.click(await screen.findByRole('button', { name: 'Allow' }));
  await waitFor(() =>
    expect(leave).toHaveBeenCalledWith('https://agent.meta.ai/back?code=1'),
  );
  const sent = () => JSON.parse(calls.findLast(([m]) => m === 'POST')[2]);
  expect(sent()).toMatchObject({ allow: true, access: 'add' });
  view.unmount();
  render(<AllowApp id={id} user={user} leave={leave} />);
  fireEvent.click(await screen.findByRole('button', { name: 'No' }));
  await waitFor(() => expect(leave).toHaveBeenCalledTimes(2));
  expect(sent()).toEqual({ allow: false });
});
