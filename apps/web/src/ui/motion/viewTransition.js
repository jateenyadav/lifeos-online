import { flushSync } from 'react-dom';
import { motionAllowed } from '../prefs.js';

const supported = () =>
  typeof document !== 'undefined' &&
  typeof document.startViewTransition === 'function';

function run(kind, update) {
  const root = document.documentElement;
  root.classList.add(`vt-${kind}`);
  let transition;
  try {
    transition = document.startViewTransition(() => flushSync(update));
  } catch {
    root.classList.remove(`vt-${kind}`);
    update();
    return;
  }
  transition.finished.finally(() => root.classList.remove(`vt-${kind}`));
}

/**
 * Changes the theme with a circle that grows from the click (or the control's centre
 * for keyboard use) and uncovers the new colours. Falls back to an instant change
 * without the View Transitions API or when motion is off.
 */
export function changeTheme(event, update) {
  if (!supported() || !motionAllowed()) {
    update();
    return;
  }
  let x = event?.clientX ?? 0;
  let y = event?.clientY ?? 0;
  if (!x && !y) {
    const box = (
      event?.currentTarget ?? event?.target
    )?.getBoundingClientRect?.();
    x = box ? box.left + box.width / 2 : window.innerWidth / 2;
    y = box ? box.top + box.height / 2 : 0;
  }
  const radius = Math.hypot(
    Math.max(x, window.innerWidth - x),
    Math.max(y, window.innerHeight - y),
  );
  const style = document.documentElement.style;
  style.setProperty('--vt-x', `${Math.round(x)}px`);
  style.setProperty('--vt-y', `${Math.round(y)}px`);
  style.setProperty('--vt-r', `${Math.ceil(radius)}px`);
  run('theme', update);
}

/** Moves between spaces and tabs with a short fade and rise of the main content. */
export function changeSpace(update) {
  if (!supported() || !motionAllowed()) {
    update();
    return;
  }
  run('space', update);
}
