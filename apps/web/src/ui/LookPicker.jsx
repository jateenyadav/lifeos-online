import { useEffect, useLayoutEffect, useRef, useState } from 'react';
import { LOOKS, useLook, usePalette, usePrefs } from './prefs.js';
import { lookHints, lookNames } from './looks.js';
import { DEFAULT_PALETTE, paletteById, palettes } from './palettes.js';
import { changeTheme } from './motion/viewTransition.js';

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

/** A colour theme sample: its ground with its two colours. */
function Swatch({ palette }) {
  const [ground, first, second] = palette.swatch;
  return (
    <span
      className="palette-swatch"
      style={{ '--g': ground, '--a': first, '--b': second }}
      aria-hidden="true"
    >
      <i />
      <i />
    </span>
  );
}

const calmPalettes = palettes.filter((item) => item.id !== DEFAULT_PALETTE);

/**
 * The three looks, then Classic's extra colour themes. One radio group, so exactly one
 * card is picked. A colour theme switches to the calm look with those colours. Saved on
 * this device.
 */
export default function LookPicker() {
  const [, setPref] = usePrefs();
  const look = useLook();
  const palette = usePalette();
  const pickLook = (value) => {
    setPref('look', value);
    if (value === 'classic') setPref('palette', DEFAULT_PALETTE);
  };
  const pickPalette = (id) => {
    setPref('palette', id);
    setPref('look', 'classic');
  };
  return (
    <fieldset className="look-picker">
      <legend>Look</legend>
      <div className="look-cards">
        {LOOKS.map((value) => {
          const checked =
            look === value && (value !== 'classic' || palette === null);
          return (
            <label key={value} className="look-card" data-checked={checked}>
              <input
                type="radio"
                name="look"
                value={value}
                className="sr-only"
                checked={checked}
                onChange={(event) => changeTheme(event, () => pickLook(value))}
              />
              <Preview look={value} />
              <span className="look-card-name">{lookNames[value]}</span>
              <small>{lookHints[value]}</small>
            </label>
          );
        })}
      </div>
      <span className="palette-heading">More calm colours</span>
      <div className="palette-cards">
        {calmPalettes.map((item) => {
          const checked = look === 'classic' && palette === item.id;
          return (
            <label
              key={item.id}
              className="look-card palette-card"
              data-checked={checked}
            >
              <input
                type="radio"
                name="look"
                value={`classic:${item.id}`}
                className="sr-only"
                checked={checked}
                onChange={(event) =>
                  changeTheme(event, () => pickPalette(item.id))
                }
              />
              <Swatch palette={item} />
              <span className="look-card-name">{item.name}</span>
              <small>{item.blurb}</small>
            </label>
          );
        })}
      </div>
      <small className="field-hint">
        Saved on this device. Beast Mode, Level Up, Classic and Carbon come in
        light and dark.
      </small>
    </fieldset>
  );
}

/** Dots for the trigger: the active look's colours. */
const lookDots = {
  beast: ['#0b0b0b', '#d4ff00', '#ff3d00'],
  arcade: ['#140c2b', '#5ef0ff', '#ff7ab6'],
};

/** The top-bar button that opens the look picker. */
export function LookMenu() {
  const look = useLook();
  const palette = usePalette();
  const [open, setOpen] = useState(false);
  const box = useRef(null);
  const pop = useRef(null);
  // keep the popover inside the screen when the trigger sits away from the right edge
  useLayoutEffect(() => {
    const el = pop.current;
    if (!open || !el) return;
    el.style.right = '0px';
    const { left } = el.getBoundingClientRect();
    if (left < 12) el.style.right = `${left - 12}px`;
  }, [open]);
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
  const name = palette ? paletteById(palette).name : lookNames[look];
  const dots = lookDots[look] ?? paletteById(palette ?? DEFAULT_PALETTE).swatch;
  return (
    <div className="look-menu" ref={box}>
      <button
        type="button"
        className="icon-button look-trigger"
        aria-label={`Look: ${name}. Change look`}
        title={`Look: ${name}`}
        aria-expanded={open}
        aria-haspopup="true"
        onClick={() => setOpen(!open)}
      >
        <span className="look-trigger-dots" aria-hidden="true">
          {dots.map((colour) => (
            <i key={colour} style={{ background: colour }} />
          ))}
        </span>
        <span className="look-trigger-word" aria-hidden="true">
          Look
        </span>
      </button>
      {open && (
        <div
          className="menu look-popover"
          role="group"
          aria-label="Look"
          ref={pop}
        >
          <LookPicker />
        </div>
      )}
    </div>
  );
}
