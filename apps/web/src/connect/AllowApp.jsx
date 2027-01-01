import { useEffect, useState } from 'react';
import { Check, Plug } from 'lucide-react';
import { apiRequest } from '../api.js';
import AccessChoices from './AccessChoices.jsx';
import './connect.css';

/*
 * "Muse wants to connect": an AI app sent the person here (docs/CONNECT_AI.md). They see who asks
 * and which account it is for, choose what it may do, and go back to the app either way.
 */
export default function AllowApp({
  id,
  user,
  busy: signingOut,
  onOtherAccount,
  onClose,
  leave = (url) => window.location.assign(url),
}) {
  const [app, setApp] = useState(null); // { name, host }
  const [access, setAccess] = useState('add');
  const [busy, setBusy] = useState('');
  const [error, setError] = useState('');
  useEffect(() => {
    const controller = new AbortController();
    apiRequest(`/connect/requests/${id}`, { signal: controller.signal })
      .then(setApp)
      .catch((failure) => {
        if (!controller.signal.aborted) setError(failure.message);
      });
    return () => controller.abort();
  }, [id]);
  async function decide(allow) {
    setBusy(allow ? 'yes' : 'no');
    setError('');
    try {
      const { redirectTo } = await apiRequest(`/connect/requests/${id}`, {
        method: 'POST',
        body: allow
          ? {
              allow,
              access,
              timeZone: Intl.DateTimeFormat().resolvedOptions().timeZone,
            }
          : { allow },
      });
      leave(redirectTo); // the buttons stay off while the browser goes back
    } catch (failure) {
      setError(failure.message);
      setBusy('');
    }
  }
  return (
    <main className="allow-page">
      <section className="allow-card" aria-labelledby="allow-title">
        <span className="connect-icon" aria-hidden="true">
          <Plug size={22} />
        </span>
        <h1 id="allow-title">
          {app ? `${app.name} wants to connect to LifeOS` : 'Connect to LifeOS'}
        </h1>
        {!app && !error && (
          <div className="loading-block" role="status" aria-label="Loading">
            <div className="skeleton skeleton-line" />
            <div className="skeleton skeleton-line" />
          </div>
        )}
        {app && (
          <>
            <p>
              It will see your notes, routines, workouts, gym and money. You
              will go back to <b>{app.host}</b>. Only press Allow if you just
              started this yourself.
            </p>
            <AccessChoices value={access} onChange={setAccess} />
          </>
        )}
        {error && (
          <div className="notice notice-danger" role="alert">
            <span>{error}</span>
          </div>
        )}
        <p className="allow-account">
          Signed in as <b>{user.email}</b>.{' '}
          <button
            type="button"
            className="link-button"
            disabled={Boolean(busy) || signingOut}
            onClick={onOtherAccount}
          >
            Use another account
          </button>
        </p>
        <div className="form-actions">
          {app ? (
            <>
              <button
                type="button"
                className="btn btn-quiet"
                disabled={Boolean(busy)}
                onClick={() => decide(false)}
              >
                {busy === 'no' ? 'Going back…' : 'No'}
              </button>
              <button
                type="button"
                className="btn btn-primary"
                disabled={Boolean(busy)}
                onClick={() => decide(true)}
              >
                <Check size={16} aria-hidden="true" />
                {busy === 'yes' ? 'Connecting…' : 'Allow'}
              </button>
            </>
          ) : (
            error && (
              <button
                type="button"
                className="btn btn-primary"
                onClick={onClose}
              >
                Open LifeOS
              </button>
            )
          )}
        </div>
      </section>
    </main>
  );
}
