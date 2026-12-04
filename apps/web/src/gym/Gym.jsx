import { Smartphone, Zap } from 'lucide-react';
import { useGymStore } from './sync.js';
import { GymContext, startQuickSession } from './actions.js';
import { profileOf } from './data.js';
import { energyPlan } from './formulas.js';
import { SyncStatus } from './parts.jsx';
import GymToday from './GymToday.jsx';
import Workout from './Workout.jsx';
import Exercises from './Exercises.jsx';
import Food from './Food.jsx';
import Progress from './Progress.jsx';
import GymCalendar from './GymCalendar.jsx';
import GymSettings from './GymSettings.jsx';
import { RankHeader, rankOf, useLevelUpBanner } from './Rank.jsx';
import { useLook } from '../ui/prefs.js';
import '../money/money.css';
import './gym.css';

export const gymTabs = [
  { id: '', label: 'Today' },
  { id: 'workout', label: 'Workout' },
  { id: 'food', label: 'Food' },
  { id: 'progress', label: 'Progress' },
  { id: 'calendar', label: 'Calendar' },
  { id: 'exercises', label: 'Exercises' },
  { id: 'settings', label: 'Settings' },
];

const screens = {
  '': GymToday,
  workout: Workout,
  food: Food,
  progress: Progress,
  calendar: GymCalendar,
  exercises: Exercises,
  settings: GymSettings,
};

export default function Gym({
  user,
  path = [],
  params = new URLSearchParams(),
  onSessionExpired,
}) {
  const { store, snap } = useGymStore(user, onSessionExpired);
  const profile = profileOf(store);
  const plan = energyPlan(profile);
  const look = useLook();
  const rank = rankOf(store, profile, user);
  useLevelUpBanner(rank.level, Boolean(snap.synced));
  const [tab = ''] = path;
  const known = tab in screens ? tab : '';
  const Screen = screens[known];
  const quick = () => {
    startQuickSession(store);
    window.location.hash = '#gym/workout';
  };
  return (
    <GymContext.Provider value={{ store, snap, profile, plan, user, look }}>
      <div className="gym-space" data-space="gym">
        <div className="page-head">
          <div>
            <span className="eyebrow">Gym</span>
            {look === 'classic' ? (
              <h1>Gym</h1>
            ) : (
              <RankHeader look={look} rank={rank} label="Gym" />
            )}
            <p>Show up, log a little, eat enough. Small wins count.</p>
          </div>
          {known !== '' && known !== 'workout' && (
            <div className="page-actions">
              <button type="button" className="btn btn-primary" onClick={quick}>
                <Zap size={17} aria-hidden="true" /> Quick session (10 min)
              </button>
            </div>
          )}
        </div>
        <nav className="tabs gym-tabs" aria-label="Gym sections">
          {gymTabs.map((entry) => (
            <a
              key={entry.id || 'today'}
              href={`#gym${entry.id ? `/${entry.id}` : ''}`}
              aria-current={known === entry.id ? 'page' : undefined}
            >
              {entry.label}
            </a>
          ))}
        </nav>
        <div className="gym-statusbar">
          <SyncStatus snap={snap} onRetry={() => store.sync()} />
          <p className="web-note">
            <Smartphone size={15} aria-hidden="true" />
            Steps and heart rate come from the LifeOS phone app.
          </p>
        </div>
        {!snap.loaded && snap.status === 'syncing' ? (
          <div className="loading-block" role="status">
            <span className="sr-only">Loading your gym data…</span>
            <div className="skeleton skeleton-hero" aria-hidden="true" />
          </div>
        ) : (
          <Screen
            key={known === 'settings' ? `settings-${snap.synced}` : known}
            params={params}
            onQuick={quick}
          />
        )}
      </div>
    </GymContext.Provider>
  );
}
