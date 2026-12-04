import { useCallback, useEffect, useRef, useState } from 'react';
import {
  ArrowRight,
  Check,
  Dumbbell,
  Eye,
  EyeOff,
  Heart,
  LockKeyhole,
  Monitor,
  NotebookPen,
  Smartphone,
  Sparkles,
  Wallet,
} from 'lucide-react';
import { apiRequest } from './api.js';
import GoogleButton from './GoogleButton.jsx';
import Dashboard from './Dashboard.jsx';
import Lumi from './ui/Lumi.jsx';
import ThemeToggle from './ui/ThemeToggle.jsx';
import { LookMenu } from './ui/LookPicker.jsx';
import { lookWord } from './ui/looks.js';
import { useLook, useTheme } from './ui/prefs.js';

function Brand() {
  return (
    <a className="brand" href="/" aria-label="LifeOS home">
      <span className="brand-mark" aria-hidden="true">
        <Sparkles size={18} />
      </span>
      <span className="brand-word">
        life<b>OS</b>
      </span>
    </a>
  );
}

const previewSpaces = [
  { id: 'notes', label: 'Notes & reminders', icon: NotebookPen },
  { id: 'workouts', label: 'Workouts', icon: Dumbbell },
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

function StoryPanel() {
  return (
    <section className="story-panel" aria-label="About LifeOS">
      <div className="story-content">
        <span className="eyebrow">
          <span className="status-dot" /> YOUR EVERYDAY, IN ONE PLACE
        </span>
        <h1>
          Make room for
          <br />
          what <em>matters.</em>
        </h1>
        <p className="story-description">
          Notes, workouts, habits, money and khata in one place. One account for
          the web and your phone.
        </p>
        <SpaceChips />
        <div className="illustration" aria-hidden="true">
          <span className="preview-label">Preview · sample data</span>
          <div className="preview-card preview-today">
            <div className="preview-hero">
              <div>
                <small>YOUR DAY, A LITTLE LIGHTER</small>
                <strong>
                  Hello, there<span>.</span>
                </strong>
              </div>
              <Lumi mood="happy" size={64} className="preview-lumi" />
            </div>
            <div className="preview-stats">
              <div className="preview-stat" data-space="routines">
                <svg viewBox="0 0 36 36" className="preview-ring">
                  <circle cx="18" cy="18" r="14" />
                  <circle
                    cx="18"
                    cy="18"
                    r="14"
                    pathLength="100"
                    strokeDasharray="67 100"
                  />
                </svg>
                <div>
                  <b>2 / 3</b>
                  <small>Routines done</small>
                </div>
              </div>
              <div className="preview-stat" data-space="workouts">
                <div className="preview-dots">
                  {[1, 0, 1, 1, 0, 1, 0].map((on, index) => (
                    <i key={index} className={on ? 'on' : ''} />
                  ))}
                </div>
                <div>
                  <b>4 sessions</b>
                  <small>Last 7 days</small>
                </div>
              </div>
            </div>
            <div className="preview-row">
              <span className="mini-check">
                <Check size={12} />
              </span>
              <span>Drink 8 glasses of water</span>
              <span className="preview-tag">Water</span>
            </div>
            <div className="preview-row">
              <span className="mini-check empty" />
              <span>Night skin care</span>
              <span className="preview-tag">Evening</span>
            </div>
          </div>
          <div className="floating-note preview-spend" data-space="money">
            <span className="preview-spend-head">
              <Wallet size={14} /> Spent this month
            </span>
            <strong>₹46,848</strong>
            <span className="preview-bar">
              <i data-cat="Shopping" style={{ width: '51%' }} />
              <i data-cat="Food" style={{ width: '25%' }} />
              <i data-cat="Bills" style={{ width: '12%' }} />
              <i data-cat="Travel" style={{ width: '7%' }} />
              <i data-cat="Health" style={{ width: '5%' }} />
            </span>
          </div>
          <div className="floating-device preview-tell" data-space="money">
            <span className="preview-tell-head">
              <Wallet size={14} /> Khata
            </span>
            <p className="preview-khata">
              <span>Rahul owes you</span>
              <b>₹2,500</b>
            </p>
            <p className="preview-khata">
              <span>You owe Priya</span>
              <b className="out">₹1,500</b>
            </p>
          </div>
        </div>
        <div className="platform-list">
          <span>
            <Monitor size={15} /> Web
          </span>
          <span>
            <Smartphone size={15} /> Android
          </span>
          <span className="platform-divider" />
          <span>One account, one place for your day</span>
        </div>
      </div>
      <p className="story-footnote">Built for real days, not perfect ones.</p>
    </section>
  );
}

/** The little pixel lifter on the Level Up login (16×16 grid). */
function PixelLifter() {
  return (
    <svg
      className="lh-sprite"
      viewBox="0 0 16 16"
      shapeRendering="crispEdges"
      aria-hidden="true"
    >
      <rect x="5" y="1" width="6" height="5" fill="#ffd9a8" />
      <rect x="5" y="1" width="6" height="2" fill="#5a3a1a" />
      <rect x="6" y="4" width="1" height="1" fill="#000" />
      <rect x="9" y="4" width="1" height="1" fill="#000" />
      <rect x="4" y="6" width="8" height="5" fill="#ff2e88" />
      <rect x="1" y="7" width="3" height="2" fill="#ffd9a8" />
      <rect x="12" y="7" width="3" height="2" fill="#ffd9a8" />
      <rect x="0" y="6" width="2" height="4" fill="#555" />
      <rect x="14" y="6" width="2" height="4" fill="#555" />
      <rect x="5" y="11" width="2" height="4" fill="#2e6bff" />
      <rect x="9" y="11" width="2" height="4" fill="#2e6bff" />
    </svg>
  );
}

const quests = [
  ['LIFT', 'Finish a session', '+100 XP'],
  ['WALK', 'Hit your step goal', '+40 XP'],
  ['EAT', 'Eat properly', '+30 XP'],
];

/** The login hero for Beast Mode and Level Up (docs/design/LOOKS.md §4). */
function LookHero({ look }) {
  const title = lookWord(look, 'loginTitle', '');
  const [first, ...rest] = title.split(' ');
  return (
    <section className="look-hero" data-hero={look} aria-label="About LifeOS">
      {look === 'beast' ? (
        <>
          <h1>
            {first} {rest.slice(0, -1).join(' ')}
            <br />
            {rest.at(-1)}
          </h1>
          <p className="lh-sub">{lookWord(look, 'loginSub', '')}</p>
          <ul className="lh-tags" aria-label="What is inside">
            {['Gym', 'Food', 'Steps', 'Money', 'Notes'].map((tag) => (
              <li key={tag}>{tag}</li>
            ))}
          </ul>
          <span className="lh-stripes" aria-hidden="true" />
        </>
      ) : (
        <>
          <span className="lh-stars" aria-hidden="true" />
          <PixelLifter />
          <h1>
            PLAYER 1<br />
            READY?
          </h1>
          <p className="lh-sub">{lookWord(look, 'loginSub', '')}</p>
          <ul className="lh-quests" aria-label="Daily quests">
            {quests.map(([name, what, xp]) => (
              <li key={name}>
                <b>{name}</b>
                <span>{what}</span>
                <em>{xp}</em>
              </li>
            ))}
          </ul>
        </>
      )}
    </section>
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

export default function App() {
  useTheme();
  const look = useLook();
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
    );

  return (
    <main className="app-shell">
      <header className="app-header">
        <Brand />
        <span className="header-note">
          {loud ? '' : 'A little more life. A little less noise.'}
        </span>
        <LookMenu />
        <ThemeToggle />
      </header>
      {loud && look === 'beast' && (
        <div className="look-marquee" aria-hidden="true">
          <span>{w('marquee', '').repeat(4)}</span>
        </div>
      )}
      {
        <div className="main-grid">
          {loud ? <LookHero look={look} /> : <StoryPanel />}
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
              <h2>
                {registering
                  ? w('registerTitle', 'A fresh start.')
                  : w('formTitle', 'Welcome back.')}
              </h2>
              <p className="login-description">
                {registering
                  ? w(
                      'registerSub',
                      'Create one account for the web and Android.',
                    )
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
                  aria-label={
                    registering ? 'Email registration' : 'Password login'
                  }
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
                      registering
                        ? 'Enter your email'
                        : 'Enter your ID or email'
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
                      aria-label={
                        showPassword ? 'Hide password' : 'Show password'
                      }
                      aria-pressed={showPassword}
                      disabled={busy}
                      onClick={() => setShowPassword(!showPassword)}
                    >
                      {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                    </button>
                  </div>
                  {registering && (
                    <>
                      <label
                        htmlFor="confirm-password"
                        className="password-label"
                      >
                        Confirm password
                      </label>
                      <input
                        id="confirm-password"
                        name="confirmPassword"
                        type={showPassword ? 'text' : 'password'}
                        autoComplete="new-password"
                        placeholder="Enter your password again"
                        value={confirmPassword}
                        onChange={(event) =>
                          setConfirmPassword(event.target.value)
                        }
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
                  <button
                    className="primary-button"
                    type="submit"
                    disabled={busy}
                  >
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
                  <p>
                    A private sample account. It is deleted within 24 hours.
                  </p>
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
        </div>
      }
    </main>
  );
}
