import { ArrowUpRight, BicepsFlexed, Check } from 'lucide-react';
import { useGymStore } from './sync.js';
import { dayInfo, nudgeLine, profileOf, totals } from './data.js';
import { dayKey, energyPlan } from './formulas.js';
import { fmt } from './parts.jsx';
import { lookWord } from '../ui/looks.js';
import { useLook } from '../ui/prefs.js';
// The Gym colour token and this card's styles are needed before the Gym chunk loads.
import './gym-base.css';

/** The small Gym card on LifeOS Today (docs/GYM.md §9). */
export default function GymCard({ user, onSessionExpired }) {
  const { store } = useGymStore(user, onSessionExpired);
  const profile = profileOf(store);
  const plan = energyPlan(profile);
  const today = dayKey();
  const info = dayInfo(store, today, profile);
  const eaten = totals(info.meals);
  const steps = info.health?.steps;
  const look = useLook();
  return (
    <a
      className={`space-stat gym-card ${info.gym ? 'is-done' : 'is-todo'}`}
      data-space="gym"
      href="#gym"
    >
      <span className="stat-label">
        <span className="stat-icon" aria-hidden="true">
          <BicepsFlexed size={16} />
        </span>
        Gym
        <ArrowUpRight className="gym-card-arrow" size={16} aria-hidden="true" />
      </span>
      <strong>
        {info.gym ? (
          <>
            <Check size={22} aria-hidden="true" /> Done today
          </>
        ) : (
          lookWord(look, 'go', 'Not yet')
        )}
      </strong>
      <small>{nudgeLine(profile.nudge, info.gym, today)}</small>
      <small className="gym-card-line">
        {steps != null ? `${fmt(steps)} steps` : 'Steps from the phone app'} ·{' '}
        {fmt(eaten.kcal)}
        {plan.target != null ? ` / ${fmt(plan.target)}` : ''} kcal eaten
      </small>
    </a>
  );
}
