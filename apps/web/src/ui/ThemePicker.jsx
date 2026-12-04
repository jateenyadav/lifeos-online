import { useEffect, useId, useRef, useState } from 'react';
import { Check, Palette } from 'lucide-react';
import { palettes, paletteById } from './palettes.js';
import { usePrefs } from './prefs.js';

/** The list of colour themes as radio buttons. Used in the header popover and in Settings. */
export function PaletteChoices({ onPicked }) {
  const [prefs, setPref] = usePrefs();
  const current = paletteById(prefs.palette).id;
  const name = useId();
  return (
    <fieldset className="palette-choices">
      <legend>Colour theme</legend>
      {palettes.map((palette) => (
        <label
          key={palette.id}
          className="palette-choice"
          data-checked={current === palette.id}
        >
          <input
            type="radio"
            name={name}
            value={palette.id}
            checked={current === palette.id}
            onChange={() => {
              setPref('palette', palette.id);
              onPicked?.(palette.id);
            }}
          />
          <span
            className="palette-swatch"
            aria-hidden="true"
            style={{
              '--sw-bg': palette.swatch[0],
              '--sw-a': palette.swatch[1],
              '--sw-b': palette.swatch[2],
            }}
          />
          <span className="palette-text">
            <b>{palette.name}</b>
            <small>{palette.blurb}</small>
          </span>
          {current === palette.id && (
            <Check className="palette-check" size={16} aria-hidden="true" />
          )}
        </label>
      ))}
    </fieldset>
  );
}

/** Header button that opens the colour theme list. */
export default function ThemePicker() {
  const [prefs] = usePrefs();
  const [open, setOpen] = useState(false);
  const box = useRef(null);
  const button = useRef(null);
  const panelId = useId();
  const current = paletteById(prefs.palette);

  useEffect(() => {
    if (!open) return undefined;
    const close = (event) => {
      if (event.type === 'keydown') {
        if (event.key !== 'Escape') return;
        setOpen(false);
        button.current?.focus();
        return;
      }
      if (!box.current?.contains(event.target)) setOpen(false);
    };
    document.addEventListener('mousedown', close);
    document.addEventListener('keydown', close);
    box.current?.querySelector('input:checked')?.focus();
    return () => {
      document.removeEventListener('mousedown', close);
      document.removeEventListener('keydown', close);
    };
  }, [open]);

  return (
    <div className="theme-picker" ref={box}>
      <button
        ref={button}
        type="button"
        className="icon-button"
        aria-label={`Colour theme: ${current.name}. Change colour theme`}
        title="Colour theme"
        aria-expanded={open}
        aria-controls={open ? panelId : undefined}
        onClick={() => setOpen(!open)}
      >
        <Palette size={18} />
      </button>
      {open && (
        <div className="theme-picker-panel" id={panelId}>
          <PaletteChoices />
        </div>
      )}
    </div>
  );
}
