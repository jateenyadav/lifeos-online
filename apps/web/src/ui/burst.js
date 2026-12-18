import { motionAllowed } from './prefs.js';

/**
 * A small spray of dots from the middle of `target`, for the moment something is done
 * (a routine checked, a reminder completed). Lives on <body> so no card clips it.
 * Does nothing when motion is off.
 */
export function burst(target, { color, count = 10 } = {}) {
  if (!target?.getBoundingClientRect || !motionAllowed()) return;
  const rect = target.getBoundingClientRect();
  if (!rect.width) return;
  const host = document.createElement('span');
  host.className = 'burst';
  host.setAttribute('aria-hidden', 'true');
  host.style.left = `${rect.left + rect.width / 2}px`;
  host.style.top = `${rect.top + rect.height / 2}px`;
  const accent =
    color || getComputedStyle(target).getPropertyValue('--space-accent');
  if (accent) host.style.setProperty('--burst', accent.trim());
  for (let index = 0; index < count; index += 1) {
    const dot = document.createElement('i');
    const angle = (360 / count) * index + Math.random() * 24;
    dot.style.setProperty('--a', `${angle}deg`);
    dot.style.setProperty('--r', `${20 + Math.random() * 18}px`);
    dot.style.setProperty('--s', `${0.6 + Math.random() * 0.7}`);
    host.append(dot);
  }
  const ring = document.createElement('b');
  host.append(ring);
  document.body.append(host);
  setTimeout(() => host.remove(), 800);
}
