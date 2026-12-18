import {
  lazy,
  Suspense,
  useCallback,
  useEffect,
  useRef,
  useState,
} from 'react';
import {
  ArrowRight,
  Dumbbell,
  Eye,
  EyeOff,
  Heart,
  LockKeyhole,
  NotebookPen,
  Sparkles,
  Wallet,
} from 'lucide-react';
import { apiRequest } from './api.js';
import GoogleButton from './GoogleButton.jsx';
import Landing from './landing/Landing.jsx';
import Curtain from './landing/Curtain.jsx';
// The signed-in screens load lazily, but their styles stay here, in the same
// place in the cascade as before (ahead of the looks), so every look still wins.
import './workspaces/today.css';
import './gym/gym-base.css';
import './workspaces/personal-ai.css';
import './money/money.css';
import './workspaces/workspaces.css';
import './shell.css';
import './workspaces/spaces.css';
import { lookWord } from './ui/looks.js';
import { useLook, useMotion, useTheme } from './ui/prefs.js';
import { preloadMotion } from './ui/motion3d.js';
import WordReveal from './ui/motion/WordReveal.jsx';

const previewSpaces = [
  { id: 'notes', label: 'Notes & reminders', icon: NotebookPen },
  { id: 'gym', label: 'Gym', icon: Dumbbell },
  { id: 'routines', label: 'Routines', icon: Heart },
  { id: 'money', label: 'Money & khata', icon: Wallet },
];

function SpaceChips({ className = '' }) {
  return (
    <ul className={`space-chips ${className}`} aria-label="What is inside">
      {previewSpaces.map(({ id, label, icon: Icon }) => (
        <li key={id} data-space={id}>
          <Icon size={15} aria-hidden="true" />
          {label}
        </li>
      ))}
    </ul>
  );
}

// The free hosted backend sleeps when idle and can take up to a minute to wake.
// A proxy in front of it may give up first with a gateway error (502/503/504),
// so the session check keeps retrying those until the server answers.
const WAKE_NOTICE_MS = 5000;
const WAKE_RETRY_MS = 3000;
const WAKE_LIMIT_MS = 90000;
const GATEWAY_ERRORS = new Set([502, 503, 504]);

const pause = (ms, signal) =>
  new Promise((resolve) => {
    const timer = setTimeout(resolve, ms);
    signal.addEventListener(
      'abort',
      () => {
        clearTimeout(timer);
        resolve();
      },
      { once: true },
    );
  });

// Retries while the sleeping server wakes (gateway errors only).
async function withWake(path, options = {}) {
  const { signal } = options;
  const started = Date.now();
  for (;;) {
    try {
      return await apiRequest(path, options);
    } catch (failure) {
      if (
        signal?.aborted ||
        !GATEWAY_ERRORS.has(failure.status) ||
        Date.now() - started >= WAKE_LIMIT_MS
      )
        throw failure;
      await pause(WAKE_RETRY_MS, signal ?? new AbortController().signal);
    }
  }
}

const restoreSession = (signal) => withWake('/auth/me', { signal });

// The signed-in app is its own chunk: the landing page does not wait for it.
const loadDashboard = () => import('./Dashboard.jsx');
const Dashboard = lazy(loadDashboard);

/** Shown for the moment the app chunk is still arriving after sign-in. */
function OpeningApp() {
  return (
    <div className="app-opening" role="status">
      <span className="app-opening-mark" aria-hidden="true" />
      <span className="sr-only">Opening your spaces…</span>
    </div>
  );
}

export default function App() {
  const mode = useTheme();
  const moving = useMotion();
  const look = useLook();
  // Fetch the animation library while the sign-in page is idle, ready for the dashboard.
  useEffect(() => {
    if (!moving) return undefined;
    const idle = window.requestIdleCallback ?? ((run) => setTimeout(run, 1200));
    const cancel = window.cancelIdleCallback ?? clearTimeout;
    const handle = idle(() => preloadMotion());
    return () => cancel(handle);
  }, [moving]);
  // Fetch the app itself while the sign-in page is idle, so signing in opens at once.
  useEffect(() => {
    const idle = window.requestIdleCallback ?? ((run) => setTimeout(run, 1500));
    const cancel = window.cancelIdleCallback ?? clearTimeout;
    const handle = idle(() => {
      loadDashboard().catch(() => {
        /* offline: it loads on sign-in instead */
      });
    });
    return () => cancel(handle);
  }, []);
  const loud = look !== 'classic';
  const w = (key, fallback) => lookWord(look, key, fallback);
  const contentRef = useRef(null);
  const errorRef = useRef(null);
  const [user, setUser] = useState(null);
  const [restoring, setRestoring] = useState(true);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [identifier, setIdentifier] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [registering, setRegistering] = useState(false);
  const [name, setName] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [waking, setWaking] = useState(false);
  // The curtain plays when someone signs in from this page (not on a restored session).
  const [entering, setEntering] = useState(false);
  const [seenUser, setSeenUser] = useState(null);
  if (user !== seenUser) {
    setSeenUser(user);
    if (user && !seenUser && !restoring) setEntering(true);
  }

  useEffect(() => {
    if (error) errorRef.current?.scrollIntoView?.({ block: 'nearest' });
  }, [error]);

  const waiting = restoring || busy;
  useEffect(() => {
    if (!waiting) return;
    const timer = setTimeout(() => setWaking(true), WAKE_NOTICE_MS);
    return () => {
      clearTimeout(timer);
      setWaking(false);
    };
  }, [waiting]);

  // The saved-session check runs in the background; the sign-in buttons stay
  // usable. Signing in first cancels it (see authenticate).
  const restoreRef = useRef(null);
  useEffect(() => {
    const controller = new AbortController();
    restoreRef.current = controller;
    restoreSession(controller.signal)
      .then((result) => {
        if (!controller.signal.aborted) setUser(result.user);
      })
      .catch((failure) => {
        if (!controller.signal.aborted && failure.status !== 401)
          setError(failure.message);
      })
      .finally(() => {
        if (!controller.signal.aborted) setRestoring(false);
      });
    return () => controller.abort();
  }, []);

  const authenticate = useCallback(async (path, body) => {
    restoreRef.current?.abort();
    setRestoring(false);
    setBusy(true);
    setError('');
    try {
      const result = await withWake(path, { method: 'POST', body });
      setUser(result.user);
      setPassword('');
      setConfirmPassword('');
      setRegistering(false);
    } catch (failure) {
      setError(failure.message);
    } finally {
      setBusy(false);
    }
  }, []);
  const googleLogin = useCallback(
    (idToken) => {
      void authenticate('/auth/google', { idToken });
    },
    [authenticate],
  );
  const googleError = useCallback((message) => setError(message), []);

  async function submit(event) {
    event.preventDefault();
    if (busy) return;
    if (!identifier.trim() || !password)
      return setError('Enter your ID/email and password.');
    if (new TextEncoder().encode(password).length > 72)
      return setError('Password must be at most 72 bytes.');
    if (registering) {
      if (!name.trim()) return setError('Enter your name.');
      if (password.length < 8)
        return setError('Password must be at least 8 characters.');
      if (password !== confirmPassword)
        return setError('Passwords do not match.');
      return authenticate('/auth/register', {
        name: name.trim(),
        email: identifier.trim(),
        password,
        confirmPassword,
      });
    }
    await authenticate('/auth/login', {
      identifier: identifier.trim(),
      password,
    });
  }

  function switchMode() {
    setRegistering(!registering);
    setError('');
    setPassword('');
    setConfirmPassword('');
    setShowPassword(false);
    contentRef.current?.scrollIntoView?.({ block: 'start' });
  }

  async function logout() {
    setBusy(true);
    setError('');
    try {
      await apiRequest('/auth/logout', { method: 'POST' });
      setUser(null);
    } catch (failure) {
      setError(failure.message);
    } finally {
      setBusy(false);
    }
  }

  function sessionExpired() {
    setUser(null);
    setError('Your session has expired. Please sign in again.');
  }

  if (user)
    return (
      <>
        <Suspense fallback={<OpeningApp />}>
          <Dashboard
            key={user.id}
            user={user}
            busy={busy}
            error={error}
            onLogout={logout}
            onAccountDeleted={() => {
              setUser(null);
              setError('');
            }}
            onSessionExpired={sessionExpired}
          />
        </Suspense>
        {entering && moving && (
          <Curtain name={user.name} onDone={() => setEntering(false)} />
        )}
      </>
    );

  return (
    <Landing
      mode={mode}
      moving={moving}
      busy={busy}
      onDemo={() => authenticate('/auth/demo')}
    >
      <section className="login-panel" aria-label="Account sign-in">
        <div className="login-content" ref={contentRef}>
          <div className="welcome-icon" aria-hidden="true">
            <Sparkles size={22} />
          </div>
          <span className="eyebrow login-eyebrow">
            {registering
              ? 'MAKE A LITTLE SPACE FOR YOURSELF'
              : 'LET’S PICK UP WHERE YOU LEFT OFF'}
          </span>
          <WordReveal as="h2" key={registering ? 'register' : 'login'}>
            {registering
              ? w('registerTitle', 'A fresh start.')
              : w('formTitle', 'Welcome back.')}
          </WordReveal>
          <p className="login-description">
            {registering
              ? w('registerSub', 'Create one account for the web and Android.')
              : w('formSub', 'Your space is waiting. Come on in.')}
          </p>
          <SpaceChips className="login-chips" />
          {error && (
            <div className="error-message" role="alert" ref={errorRef}>
              {error}
            </div>
          )}
          {waiting && (restoring || waking) && (
            <p className="session-note" role="status">
              {waking
                ? 'Waking up the server, this can take up to a minute…'
                : 'Checking your session…'}
            </p>
          )}
          <>
            <form
              onSubmit={submit}
              aria-label={registering ? 'Email registration' : 'Password login'}
            >
              {registering && (
                <>
                  <label htmlFor="name">Your name</label>
                  <input
                    id="name"
                    name="name"
                    autoComplete="name"
                    placeholder="Enter your name"
                    maxLength={100}
                    value={name}
                    onChange={(event) => setName(event.target.value)}
                    disabled={busy}
                    required
                  />
                </>
              )}
              <label
                htmlFor="identifier"
                className={registering ? 'password-label' : undefined}
              >
                {registering ? 'Email address' : 'Your ID or email'}
              </label>
              <input
                id="identifier"
                name="identifier"
                type={registering ? 'email' : 'text'}
                autoComplete={registering ? 'email' : 'username'}
                autoCapitalize="none"
                spellCheck={false}
                placeholder={
                  registering ? 'Enter your email' : 'Enter your ID or email'
                }
                maxLength={254}
                value={identifier}
                onChange={(event) => setIdentifier(event.target.value)}
                disabled={busy}
                required
              />
              <label htmlFor="password" className="password-label">
                Password
              </label>
              <div className="password-field">
                <input
                  id="password"
                  name="password"
                  type={showPassword ? 'text' : 'password'}
                  autoComplete={
                    registering ? 'new-password' : 'current-password'
                  }
                  placeholder={
                    registering
                      ? 'At least 8 characters'
                      : 'Enter your password'
                  }
                  value={password}
                  onChange={(event) => setPassword(event.target.value)}
                  disabled={busy}
                  required
                />
                <button
                  type="button"
                  className="password-toggle"
                  aria-label={showPassword ? 'Hide password' : 'Show password'}
                  aria-pressed={showPassword}
                  disabled={busy}
                  onClick={() => setShowPassword(!showPassword)}
                >
                  {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                </button>
              </div>
              {registering && (
                <>
                  <label htmlFor="confirm-password" className="password-label">
                    Confirm password
                  </label>
                  <input
                    id="confirm-password"
                    name="confirmPassword"
                    type={showPassword ? 'text' : 'password'}
                    autoComplete="new-password"
                    placeholder="Enter your password again"
                    value={confirmPassword}
                    onChange={(event) => setConfirmPassword(event.target.value)}
                    disabled={busy}
                    required
                  />
                  <p className="session-help">
                    Use at least 8 characters. Maximum 72 bytes.
                  </p>
                </>
              )}
              <p className="session-help">
                <LockKeyhole size={12} /> Your session stays private on this
                device.
              </p>
              <button className="primary-button" type="submit" disabled={busy}>
                {busy
                  ? registering
                    ? w('busy', 'Creating your account…')
                    : w('busy', 'Signing you in…')
                  : registering
                    ? w('registerSubmit', 'Create account')
                    : w('submit', 'Sign in')}
                <ArrowRight size={18} />
              </button>
            </form>
            <div className="auth-demo-block">
              <button
                type="button"
                className="auth-demo"
                onClick={() => authenticate('/auth/demo')}
                disabled={busy}
              >
                <Sparkles size={18} aria-hidden="true" />
                {w('demo', 'Just looking? Try the demo, no sign-up')}
              </button>
              <p>A private sample account. It is deleted within 24 hours.</p>
            </div>
            <button
              type="button"
              className="auth-switch"
              onClick={switchMode}
              disabled={busy}
            >
              {registering
                ? w('backToLogin', 'Already have an account? Sign in')
                : w('register', 'New here? Create account')}
            </button>
            <div className="divider">
              <span />
              or keep it simple
              <span />
            </div>
            <GoogleButton
              onCredential={googleLogin}
              onError={googleError}
              disabled={busy}
              label={w('google', 'Continue with Google')}
              theme={loud ? 'filled_black' : 'outline'}
            />
            <p className="access-note">
              Google creates your account on your first sign-in.
            </p>
          </>
          <div className="secure-note">
            <LockKeyhole size={13} />
            <span>A secure start to something good.</span>
          </div>
        </div>
        <footer className="login-footer">
          <span>MADE FOR YOUR EVERYDAY</span>
          <span>LifeOS · First chapter</span>
        </footer>
      </section>
    </Landing>
  );
}
