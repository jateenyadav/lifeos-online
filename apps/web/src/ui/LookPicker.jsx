import { useEffect, useRef, useState } from 'react';
import { Palette } from 'lucide-react';
import { LOOKS, useLook, usePrefs } from './prefs.js';
import { lookHints, lookNames } from './looks.js';

/** A tiny live sample of a look. It draws with its own colours, whatever look is active. */
function Preview({ look }) {
  return (
    <span className="look-preview" data-preview={look} aria-hidden="true">
      <span className="lp-head">
        {look === 'beast' ? (
          <>
            DAY <b>214</b>
          </>
        ) : look === 'arcade' ? (
          'LVL 12'
        ) : (
          <>
            Hello<b>.</b>
          </>
        )}
      </span>
      {look === 'arcade' && <span className="lp-xp" />}
      <span className="lp-go">
        {look === 'beast'
          ? 'YOU SAID YOU WOULD.'
          : look === 'arcade'
            ? 'QUEST: SHOW UP'
            : 'Show up first.'}
      </span>
      <span className="lp-card">
        <span className="lp-ring" />
        <span className="lp-bar">
          <i />
        </span>
      </span>
    </span>
  );
}

/** Three cards, one per look. Saved on this device. */
export default function LookPicker() {
  const [, setPref] = usePrefs();
  const look = useLook();
  return (
    <fieldset className="look-picker">
      <legend>Look</legend>
      <div className="look-cards">
        {LOOKS.map((value) => (
          <label
            key={value}
            className="look-card"
            data-checked={look === value}
          >
            <input
              type="radio"
              name="look"
              value={value}
              className="sr-only"
              checked={look === value}
              onChange={() => setPref('look', value)}
            />
            <Preview look={value} />
            <span className="look-card-name">{lookNames[value]}</span>
            <small>{lookHints[value]}</small>
          </label>
        ))}
      </div>
      <small className="field-hint">
        Saved on this device. Beast Mode and Level Up are dark only.
      </small>
    </fieldset>
  );
}

/** The top-bar button that opens the look picker. */
export function LookMenu() {
  const look = useLook();
  const [open, setOpen] = useState(false);
  const box = useRef(null);
  useEffect(() => {
    if (!open) return undefined;
    const close = (event) => {
      if (
        event.type === 'keydown'
          ? event.key === 'Escape'
          : !box.current?.contains(event.target)
      )
        setOpen(false);
    };
    document.addEventListener('mousedown', close);
    document.addEventListener('keydown', close);
    return () => {
      document.removeEventListener('mousedown', close);
      document.removeEventListener('keydown', close);
    };
  }, [open]);
  return (
    <div className="look-menu" ref={box}>
      <button
        type="button"
        className="icon-button"
        aria-label={`Look: ${lookNames[look]}. Change look`}
        title={`Look: ${lookNames[look]}`}
        aria-expanded={open}
        aria-haspopup="true"
        onClick={() => setOpen(!open)}
      >
        <Palette size={18} />
      </button>
      {open && (
        <div className="menu look-popover" role="group" aria-label="Look">
          <LookPicker />
        </div>
      )}
    </div>
  );
}
