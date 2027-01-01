import { useEffect, useRef, useState } from 'react';
import { ArrowLeft, Check, Copy, KeyRound, Plug } from 'lucide-react';
import { apiRequest } from '../api.js';
import { Chips } from '../ui/Sheet.jsx';
import AccessChoices, { accessLabel } from './AccessChoices.jsx';
import { museConnect, museDaily } from './muse.js';
import './connect.css';

/*
 * Settings → Connect your AI (docs/CONNECT_AI.md). Makes a key for Claude or another AI app,
 * shows how to add it, lists what is connected and what those apps saved.
 */
/** "just now", "12 min ago", "3 h ago", then the day. */
export function ago(value, now = Date.now()) {
  const minutes = Math.floor((now - Date.parse(value)) / 60000);
  if (minutes < 1) return 'just now';
  if (minutes < 60) return `${minutes} min ago`;
  if (minutes < 24 * 60) return `${Math.floor(minutes / 60)} h ago`;
  return new Date(value).toLocaleDateString('en-IN', {
    day: 'numeric',
    month: 'short',
  });
}

/** The key screen replaces a long form, so start reading at its top. */
const startHere = (node) => node?.focus();

/** Text that is easy to copy: one button, and still selectable by hand if copying is blocked. */
function CopyField({ label, value, multiline = false }) {
  const [state, setState] = useState('');
  const box = useRef(null);
  const timer = useRef(null);
  useEffect(() => () => clearTimeout(timer.current), []);
  async function copy() {
    try {
      await navigator.clipboard.writeText(value);
      setState('Copied');
    } catch {
      box.current?.select();
      setState('Selected. Press Ctrl or ⌘ + C.');
    }
    clearTimeout(timer.current);
    timer.current = setTimeout(() => setState(''), 4000);
  }
  const Input = multiline ? 'textarea' : 'input';
  return (
    <div className="copy-field">
      <label className="field">
        <span>{label}</span>
        <Input
          ref={box}
          readOnly
          rows={multiline ? 6 : undefined}
          value={value}
          spellCheck="false"
          autoComplete="off"
          onFocus={(event) => event.target.select()}
        />
      </label>
      <button
        type="button"
        className="btn btn-quiet"
        aria-label={`Copy ${label.toLowerCase()}`}
        onClick={copy}
      >
        {state === 'Copied' ? <Check size={16} /> : <Copy size={16} />}
        {state === 'Copied' ? 'Copied' : 'Copy'}
      </button>
      <small className="field-hint" role="status">
        {state && state !== 'Copied' ? state : ''}
      </small>
    </div>
  );
}

function Steps({ address, apiKey }) {
  const [app, setApp] = useState('claude');
  return (
    <>
      <Chips
        label="Which app?"
        options={[
          { value: 'claude', label: 'Claude app or website' },
          { value: 'code', label: 'Claude Code' },
        ]}
        value={app}
        onChange={setApp}
      />
      {app === 'claude' ? (
        <>
          <CopyField label="Address" value={address} />
          <CopyField label="Key" value={apiKey} />
          <ol className="connect-steps">
            <li>
              Open{' '}
              <a
                href="https://claude.ai/customize/connectors"
                target="_blank"
                rel="noreferrer"
              >
                Claude’s connectors page
              </a>
              . Sign in if it asks.
            </li>
            <li>
              Press <b>+ Add</b>, then <b>Add custom connector</b>.
            </li>
            <li>
              Paste the address. Press <b>Continue</b>.
            </li>
            <li>
              Under <b>Sign-in method</b> choose <b>API key</b>. Paste the key.
              Leave <b>Send as</b> on <b>Authorization: Bearer</b>.
            </li>
            <li>
              Press <b>Add</b>. Then ask Claude: “What is left for me today in
              LifeOS?”
            </li>
          </ol>
          <p className="field-hint">
            Added once on the website, it also works in the Claude phone app.
          </p>
        </>
      ) : (
        <>
          <CopyField
            multiline
            label="Command"
            value={`claude mcp add --scope user --transport http lifeos ${address} --header "Authorization: Bearer ${apiKey}"`}
          />
          <ol className="connect-steps">
            <li>Open the terminal and paste the command. Press Enter.</li>
            <li>
              Start Claude Code and ask: “What is left for me today in LifeOS?”
            </li>
          </ol>
        </>
      )}
    </>
  );
}

/** Muse signs in by itself (docs/CONNECT_AI.md §1), so there is no key: two messages to paste. */
function Muse({ address }) {
  return (
    <div className="connect-muse">
      <CopyField
        multiline
        label="Message 1: connect"
        value={museConnect(address)}
      />
      <ol className="connect-steps">
        <li>Paste message 1 in a new Muse chat and send it.</li>
        <li>
          Muse shows a sign-in link. Open it in Safari or Chrome, sign in to
          LifeOS and press <b>Allow</b>.
        </li>
        <li>
          On your phone open LifeOS, then <b>More</b>, then <b>Money sync</b>,
          and turn it on. Without this, payments are not saved.
        </li>
        <li>Paste message 2 in the same chat.</li>
      </ol>
      <CopyField
        multiline
        label="Message 2: payments every day"
        value={museDaily}
      />
    </div>
  );
}

function NewKey({ onMade, onCancel }) {
  const [name, setName] = useState('Claude');
  const [access, setAccess] = useState('edit');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  async function submit(event) {
    event.preventDefault();
    if (!name.trim()) return setError('Give the connection a name.');
    setBusy(true);
    setError('');
    try {
      const { key } = await apiRequest('/connect/keys', {
        method: 'POST',
        body: {
          name: name.trim(),
          access,
          timeZone: Intl.DateTimeFormat().resolvedOptions().timeZone,
        },
      });
      onMade(key);
    } catch (failure) {
      setError(failure.message);
      setBusy(false);
    }
  }
  return (
    <form className="form" onSubmit={submit}>
      <label className="field">
        <span>Name</span>
        <input
          value={name}
          maxLength={60}
          onChange={(event) => setName(event.target.value)}
        />
        <small className="field-hint">
          So you know which app it is, like “Claude on my laptop”.
        </small>
      </label>
      <AccessChoices value={access} onChange={setAccess} />
      {error && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      <div className="form-actions">
        {onCancel && (
          <button
            type="button"
            className="btn btn-quiet"
            disabled={busy}
            onClick={onCancel}
          >
            Cancel
          </button>
        )}
        <button className="btn btn-primary" disabled={busy}>
          <KeyRound size={16} aria-hidden="true" />
          {busy ? 'Making the key…' : 'Make a key'}
        </button>
      </div>
    </form>
  );
}

function Connection({ item, onOff }) {
  const [asking, setAsking] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  async function switchOff() {
    setBusy(true);
    setError('');
    try {
      await apiRequest(`/connect/keys/${item.id}`, { method: 'DELETE' });
      onOff();
    } catch (failure) {
      setError(failure.message);
      setBusy(false);
    }
  }
  return (
    <li className="connect-item">
      <div>
        <strong>{item.name}</strong>
        <small>
          {accessLabel(item.access)}.{' '}
          {item.lastUsedAt ? `Used ${ago(item.lastUsedAt)}.` : 'Not used yet.'}{' '}
          {item.hint ? `Key ends in ${item.hint}.` : 'Signed in, no key.'}
        </small>
        {error && (
          <small className="field-error" role="alert">
            {error}
          </small>
        )}
      </div>
      {asking ? (
        <div className="row-actions">
          <button
            type="button"
            className="btn btn-sm btn-danger-quiet"
            disabled={busy}
            onClick={switchOff}
          >
            {busy ? 'Switching off…' : 'Yes, switch off'}
          </button>
          <button
            type="button"
            className="btn btn-sm btn-quiet"
            disabled={busy}
            onClick={() => setAsking(false)}
          >
            Keep
          </button>
        </div>
      ) : (
        <button
          type="button"
          className="btn btn-sm btn-quiet"
          aria-label={`Switch off ${item.name}`}
          onClick={() => setAsking(true)}
        >
          Switch off
        </button>
      )}
    </li>
  );
}

/** The row in Settings that opens this screen. */
export function ConnectAiRow({ onOpen }) {
  return (
    <div className="settings-row connect-row">
      <span className="connect-icon" aria-hidden="true">
        <Plug size={20} />
      </span>
      <div>
        <strong>Connect your AI</strong>
        <small className="field-hint">
          Tell Claude “add 250 for lunch” and it is saved here.
        </small>
      </div>
      <button type="button" className="btn btn-sm btn-quiet" onClick={onOpen}>
        Open
      </button>
    </div>
  );
}

export default function ConnectAi({ onBack }) {
  const [view, setView] = useState(null); // { address, keys, changes }
  const [error, setError] = useState('');
  const [made, setMade] = useState('');
  const [adding, setAdding] = useState(false);
  const [muse, setMuse] = useState(false);
  const [round, setRound] = useState(0);
  const load = () => setRound((count) => count + 1);
  useEffect(() => {
    const controller = new AbortController();
    apiRequest('/connect', { signal: controller.signal })
      .then((data) => {
        setView(data);
        setError('');
      })
      .catch((failure) => {
        if (!controller.signal.aborted) setError(failure.message);
      });
    return () => controller.abort();
  }, [round]);

  const back = (
    <button type="button" className="link-button" onClick={onBack}>
      <ArrowLeft size={16} aria-hidden="true" />
      All settings
    </button>
  );
  if (made)
    return (
      <div className="connect">
        <div className="notice notice-warn" tabIndex={-1} ref={startHere}>
          <span>
            <b>Copy the key now.</b> LifeOS shows it only this once. Treat it
            like a password: whoever has it can open your LifeOS data.
          </span>
        </div>
        <Steps address={view.address} apiKey={made} />
        <div className="form-actions">
          <button
            type="button"
            className="btn btn-primary"
            onClick={() => {
              setMade('');
              setAdding(false);
              load();
            }}
          >
            Done
          </button>
        </div>
      </div>
    );
  return (
    <div className="connect">
      {back}
      <p>
        Give Claude (or another AI app) a key, then just talk to it. It can save
        notes, reminders, routines, workouts, meals and money here, and answer
        questions about them.
      </p>
      {error && (
        <div className="notice notice-danger" role="alert">
          <span>{error}</span>
          <button type="button" className="btn btn-sm btn-quiet" onClick={load}>
            Try again
          </button>
        </div>
      )}
      {!view && !error && (
        <div className="loading-block" aria-label="Loading">
          <div className="skeleton skeleton-line" />
          <div className="skeleton skeleton-line" />
        </div>
      )}
      {view && (
        <>
          {view.keys.length > 0 && (
            <section aria-labelledby="connect-apps">
              <h3 id="connect-apps">Connected apps</h3>
              <ul className="connect-list">
                {view.keys.map((item) => (
                  <Connection key={item.id} item={item} onOff={load} />
                ))}
              </ul>
              <p className="field-hint">
                A key stops by itself after 90 days without use.
              </p>
            </section>
          )}
          <section aria-labelledby="connect-muse">
            <h3 id="connect-muse">Muse</h3>
            {muse ? (
              <Muse address={view.address} />
            ) : (
              <div className="connect-muse">
                <p className="field-hint">
                  Muse needs no key. It can also read the payments in your
                  e-mails every day and save them here, each one once.
                </p>
                <button
                  type="button"
                  className="btn btn-primary"
                  onClick={() => setMuse(true)}
                >
                  Connect Muse
                </button>
              </div>
            )}
          </section>
          {(adding || !view.keys.length) && <h3>Claude or another app</h3>}
          {adding || !view.keys.length ? (
            <NewKey
              onMade={setMade}
              onCancel={view.keys.length ? () => setAdding(false) : null}
            />
          ) : (
            <button
              type="button"
              className="btn btn-primary"
              onClick={() => setAdding(true)}
            >
              Connect another app
            </button>
          )}
          {view.changes.length > 0 && (
            <section aria-labelledby="connect-changes">
              <h3 id="connect-changes">What AI saved</h3>
              <ul className="connect-list">
                {view.changes.map((change) => (
                  <li key={change.id} className="connect-item">
                    <div>
                      <span data-gone={change.takenBack || undefined}>
                        {change.summary}
                      </span>
                      <small>
                        {change.app}, {ago(change.at)}
                      </small>
                    </div>
                    {change.takenBack && (
                      <span className="badge">Taken back</span>
                    )}
                  </li>
                ))}
              </ul>
            </section>
          )}
        </>
      )}
    </div>
  );
}
