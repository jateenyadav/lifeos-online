import { useEffect, useState } from 'react';
import { Smartphone } from 'lucide-react';
import { useSync } from './client.js';
import { dayLabel } from './format.js';

/** "just now", "2 min ago", "3 h ago", "yesterday", "on 2 Dec". */
export function syncedAgo(iso, now = Date.now()) {
  const at = new Date(iso).getTime();
  if (!Number.isFinite(at)) return '';
  const seconds = Math.max(0, Math.round((now - at) / 1000));
  if (seconds < 45) return 'just now';
  const minutes = Math.max(1, Math.round(seconds / 60));
  if (minutes < 60) return `${minutes} min ago`;
  const hours = Math.round(minutes / 60);
  if (hours < 24) return `${hours} h ago`;
  if (hours < 48) return 'yesterday';
  const date = new Date(at);
  const key = `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
  return `on ${dayLabel(key)}`;
}

/** Re-renders every `every` ms so relative times stay true. */
function useNow(every = 15000) {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => {
    const timer = setInterval(() => setNow(Date.now()), every);
    return () => clearInterval(timer);
  }, [every]);
  return now;
}

const fullTime = (iso) =>
  new Date(iso).toLocaleString('en-IN', {
    day: 'numeric',
    month: 'short',
    hour: 'numeric',
    minute: '2-digit',
  });

function SyncedText({ at }) {
  const now = useNow();
  return (
    <>
      Phone synced{' '}
      <time dateTime={at} title={fullTime(at)}>
        {syncedAgo(at, now)}
      </time>
    </>
  );
}

/** Small status for the Money header. Shows only for a linked account. */
export function SyncBadge() {
  const sync = useSync();
  if (!sync?.linked) return null;
  return (
    <span className="sync-badge" data-testid="sync-badge">
      <i className="sync-dot" aria-hidden="true" />
      <span>
        {sync.lastPhoneSyncAt ? (
          <SyncedText at={sync.lastPhoneSyncAt} />
        ) : (
          'Phone linked'
        )}
      </span>
    </span>
  );
}

/** The status line on the Money overview. */
export function SyncLine() {
  const sync = useSync();
  if (!sync) return null;
  if (!sync.linked)
    return (
      <p className="sync-line is-off" data-testid="sync-line">
        <Smartphone size={16} aria-hidden="true" />
        <span>
          Turn on Money sync in the LifeOS phone app (More → Money sync) to see
          your phone&apos;s payments here.
        </span>
      </p>
    );
  return (
    <p className="sync-line is-on" data-testid="sync-line">
      <i className="sync-dot" aria-hidden="true" />
      <span>
        <strong>
          {sync.lastPhoneSyncAt ? (
            <SyncedText at={sync.lastPhoneSyncAt} />
          ) : (
            'Phone linked. Waiting for its first sync.'
          )}
        </strong>{' '}
        <small>
          Payments your phone captures show up here, and changes you make here
          go back to your phone.
        </small>
      </span>
    </p>
  );
}
