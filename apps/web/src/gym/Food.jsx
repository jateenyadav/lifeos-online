import { useState } from 'react';
import {
  ChevronLeft,
  ChevronRight,
  Copy,
  Pencil,
  Plus,
  Search,
  Trash2,
} from 'lucide-react';
import { Sheet } from '../ui/Sheet.jsx';
import { useGym } from './actions.js';
import { useFoods } from './library.js';
import {
  longDay,
  lowIntakeLine,
  mealFrom,
  nowTime,
  overTargetLine,
  rescaleMeal,
  slots,
  totals,
} from './data.js';
import { addDays, dayKey } from './formulas.js';
import { GymMeter, GymRing, NumberInput, QtyStepper, fmt } from './parts.jsx';
import { uuid } from './sync.js';

function FoodPicker({ slot, date, onClose }) {
  const { store } = useGym();
  const foods = useFoods(store);
  const [text, setText] = useState('');
  const [chosen, setChosen] = useState(null);
  const [qty, setQty] = useState(1);
  const term = text.trim().toLowerCase();
  const shown = foods.list
    .filter(
      (f) =>
        !term ||
        f.name.toLowerCase().includes(term) ||
        String(f.group ?? '')
          .toLowerCase()
          .includes(term),
    )
    .slice(0, 40);
  const add = () => {
    store.put(
      'meal',
      uuid(),
      mealFrom(chosen, { qty, date, slot: slot.id, time: nowTime() }),
    );
    onClose();
  };
  return (
    <Sheet title={`Add to ${slot.label.toLowerCase()}`} onClose={onClose}>
      {chosen ? (
        <div className="form">
          <p>
            <strong>{chosen.name}</strong>
            <br />
            <small className="hint">
              1 serving = {chosen.serving}
              {chosen.grams ? ` (${fmt(chosen.grams)} g)` : ''} · approx{' '}
              {fmt(chosen.kcal)} kcal, {fmt(chosen.proteinG, 1)} g protein
            </small>
          </p>
          <div className="stepper-row">
            <span>Servings</span>
            <QtyStepper
              value={qty}
              onChange={setQty}
              label={`${chosen.name} servings`}
            />
          </div>
          <p className="hint">
            About {fmt(chosen.kcal * qty)} kcal ·{' '}
            {fmt(chosen.proteinG * qty, 1)} g protein
          </p>
          <div className="row-actions">
            <button
              type="button"
              className="btn btn-quiet"
              onClick={() => setChosen(null)}
            >
              Back
            </button>
            <button type="button" className="btn btn-primary" onClick={add}>
              Add {chosen.name}
            </button>
          </div>
        </div>
      ) : (
        <>
          <label className="search-box">
            <Search size={16} aria-hidden="true" />
            <span className="sr-only">Search foods</span>
            <input
              type="search"
              placeholder="Roti, dal, paneer…"
              value={text}
              onChange={(event) => setText(event.target.value)}
            />
          </label>
          {foods.error && <p className="hint">{foods.error}</p>}
          {foods.loading && <p className="hint">Loading foods…</p>}
          <ul className="food-pick-list">
            {shown.map((food) => (
              <li key={food.id}>
                <button
                  type="button"
                  onClick={() => {
                    setChosen(food);
                    setQty(1);
                  }}
                >
                  <span>
                    <strong>{food.name}</strong>
                    <small>
                      {food.serving} · {food.group}
                    </small>
                  </span>
                  <b>{fmt(food.kcal)} kcal</b>
                </button>
              </li>
            ))}
          </ul>
          <p className="hint">Values are approximate. Home recipes vary.</p>
        </>
      )}
    </Sheet>
  );
}

function FoodForm({ food, onClose }) {
  const { store } = useGym();
  const [values, setValues] = useState({
    name: food?.name ?? '',
    serving: food?.serving ?? '1 serving',
    grams: food?.grams ?? null,
    kcal: food?.kcal ?? null,
    proteinG: food?.proteinG ?? null,
    carbsG: food?.carbsG ?? null,
    fatG: food?.fatG ?? null,
  });
  const [error, setError] = useState('');
  const set = (key) => (value) => setValues({ ...values, [key]: value });
  const save = (event) => {
    event.preventDefault();
    if (!values.name.trim() || !values.serving.trim())
      return setError('Add a name and a serving, like “1 bowl”.');
    if (values.kcal == null)
      return setError('Add the calories for one serving.');
    const clamp = (v, max) => Math.min(max, Math.max(0, Number(v) || 0));
    store.put('food', food?.id ?? uuid(), {
      name: values.name.trim().slice(0, 80),
      serving: values.serving.trim().slice(0, 40),
      grams: values.grams == null ? null : clamp(values.grams, 10000),
      kcal: clamp(values.kcal, 5000),
      proteinG: clamp(values.proteinG, 500),
      carbsG: clamp(values.carbsG, 500),
      fatG: clamp(values.fatG, 500),
      barcode: food?.barcode ?? null,
    });
    onClose();
  };
  const num = (key, label) => (
    <label className="field">
      <span>{label}</span>
      <NumberInput
        label={label}
        min="0"
        value={values[key]}
        onChange={set(key)}
      />
    </label>
  );
  return (
    <Sheet title={food ? 'Edit food' : 'New food'} onClose={onClose}>
      <form className="form" onSubmit={save}>
        <label className="field">
          <span>Name</span>
          <input
            value={values.name}
            maxLength={80}
            onChange={(event) => set('name')(event.target.value)}
          />
        </label>
        <div className="form-grid">
          <label className="field">
            <span>One serving is</span>
            <input
              value={values.serving}
              maxLength={40}
              onChange={(event) => set('serving')(event.target.value)}
            />
          </label>
          {num('grams', 'Grams (optional)')}
          {num('kcal', 'Calories (kcal)')}
          {num('proteinG', 'Protein (g)')}
          {num('carbsG', 'Carbs (g)')}
          {num('fatG', 'Fat (g)')}
        </div>
        {error && (
          <p className="field-error" role="alert">
            {error}
          </p>
        )}
        <div className="row-actions">
          <button type="button" className="btn btn-quiet" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn-primary">
            Save food
          </button>
        </div>
      </form>
    </Sheet>
  );
}

export function FoodSummary({ meals, date, plan }) {
  const today = dayKey();
  const eaten = totals(meals);
  const over = overTargetLine(eaten.kcal, plan.target);
  const calm = lowIntakeLine({
    date,
    today,
    hour: new Date().getHours(),
    eaten: eaten.kcal,
    mealCount: meals.length,
    bmr: plan.bmr,
  });
  return (
    <section className="card hero-card food-hero" aria-label="Food totals">
      {plan.target != null && (
        <GymRing
          value={eaten.kcal}
          max={plan.target}
          size={132}
          label={`${fmt(eaten.kcal)} of ${fmt(plan.target)} kcal`}
        >
          <strong>{fmt(eaten.kcal)}</strong>
          <small>of {fmt(plan.target)}</small>
        </GymRing>
      )}
      <div className="gym-stack">
        <span className="label">Eaten</span>
        <strong className="big-number" data-testid="food-eaten">
          {fmt(eaten.kcal)} kcal
        </strong>
        <small className="hint" data-testid="food-target">
          {plan.target != null
            ? `Your target is about ${fmt(plan.target)} kcal a day.`
            : 'Add height, weight and birth year in Settings to see a target.'}
        </small>
        <span className="gym-protein">
          <small data-testid="food-protein">
            Protein {fmt(eaten.proteinG)} g
            {plan.protein
              ? ` of ${fmt(plan.protein)} g (good range ${fmt(plan.proteinRange[0])} to ${fmt(plan.proteinRange[1])} g)`
              : ''}
          </small>
          {plan.protein ? (
            <GymMeter
              value={eaten.proteinG}
              max={plan.protein}
              tone="info"
              label="Protein"
            />
          ) : null}
        </span>
        <small className="hint">
          Carbs {fmt(eaten.carbsG)} g · Fat {fmt(eaten.fatG)} g · approx
        </small>
        {over && <p className="gym-calm">{over}</p>}
        {calm && <p className="gym-calm">{calm}</p>}
      </div>
    </section>
  );
}

export default function Food() {
  const { store, plan } = useGym();
  const today = dayKey();
  const [date, setDate] = useState(today);
  const [adding, setAdding] = useState(null);
  const [editingFood, setEditingFood] = useState(null); // null | 'new' | food
  const meals = store.list('meal').filter((m) => m.date === date);
  const yesterday = store
    .list('meal')
    .filter((m) => m.date === addDays(date, -1));
  const myFoods = [...store.list('food')].sort((a, b) =>
    a.name.localeCompare(b.name),
  );
  const copyYesterday = (slot) => {
    for (const meal of yesterday.filter((m) => m.slot === slot.id)) {
      const copy = { ...meal, date };
      delete copy.id;
      delete copy.updatedAt;
      store.put('meal', uuid(), copy);
    }
  };
  return (
    <div className="gym-page">
      <div className="toolbar">
        <div className="month-picker" role="group" aria-label="Choose day">
          <button
            type="button"
            className="icon-button"
            aria-label="Previous day"
            onClick={() => setDate(addDays(date, -1))}
          >
            <ChevronLeft size={18} />
          </button>
          <label>
            <span className="sr-only">Day</span>
            <input
              type="date"
              value={date}
              max={today}
              onChange={(event) =>
                event.target.value && setDate(event.target.value)
              }
            />
            <strong aria-hidden="true">
              {date === today ? 'Today' : longDay(date)}
            </strong>
          </label>
          <button
            type="button"
            className="icon-button"
            aria-label="Next day"
            disabled={date >= today}
            onClick={() => setDate(addDays(date, 1))}
          >
            <ChevronRight size={18} />
          </button>
        </div>
      </div>
      <FoodSummary meals={meals} date={date} plan={plan} />
      <div className="food-slots">
        {slots.map((slot) => {
          const items = meals
            .filter((m) => m.slot === slot.id)
            .sort((a, b) => a.time.localeCompare(b.time));
          const before = yesterday.filter((m) => m.slot === slot.id);
          const sum = totals(items);
          return (
            <section
              key={slot.id}
              className="card food-slot"
              aria-label={slot.label}
            >
              <header className="card-head">
                <h2>{slot.label}</h2>
                <span className="hint">
                  {fmt(sum.kcal)} kcal · {fmt(sum.proteinG)} g protein
                </span>
              </header>
              {items.length > 0 && (
                <ul className="meal-list">
                  {items.map((meal) => (
                    <li key={meal.id}>
                      <span>
                        <strong>{meal.name}</strong>
                        <small>
                          {fmt(meal.kcal)} kcal · {fmt(meal.proteinG, 1)} g
                          protein
                        </small>
                      </span>
                      <QtyStepper
                        value={meal.qty}
                        label={`${meal.name} servings`}
                        onChange={(qty) =>
                          store.put('meal', meal.id, rescaleMeal(meal, qty))
                        }
                      />
                      <button
                        type="button"
                        className="icon-button"
                        aria-label={`Remove ${meal.name}`}
                        onClick={() => store.remove('meal', meal.id)}
                      >
                        <Trash2 size={15} />
                      </button>
                    </li>
                  ))}
                </ul>
              )}
              <div className="row-actions wrap">
                <button
                  type="button"
                  className="btn btn-quiet btn-sm"
                  onClick={() => setAdding(slot)}
                >
                  <Plus size={14} aria-hidden="true" /> Add to{' '}
                  {slot.label.toLowerCase()}
                </button>
                {before.length > 0 && (
                  <button
                    type="button"
                    className="btn btn-quiet btn-sm"
                    onClick={() => copyYesterday(slot)}
                  >
                    <Copy size={14} aria-hidden="true" /> Copy yesterday’s{' '}
                    {slot.label.toLowerCase()}
                  </button>
                )}
              </div>
            </section>
          );
        })}
      </div>
      <section className="card list-card" aria-label="My foods">
        <header className="card-head">
          <h2>My foods</h2>
          <button
            type="button"
            className="btn btn-quiet btn-sm"
            onClick={() => setEditingFood('new')}
          >
            <Plus size={14} aria-hidden="true" /> New food
          </button>
        </header>
        {myFoods.length ? (
          <ul className="meal-list">
            {myFoods.map((food) => (
              <li key={food.id}>
                <span>
                  <strong>{food.name}</strong>
                  <small>
                    {food.serving} · {fmt(food.kcal)} kcal ·{' '}
                    {fmt(food.proteinG, 1)} g protein
                  </small>
                </span>
                <button
                  type="button"
                  className="icon-button"
                  aria-label={`Edit ${food.name}`}
                  onClick={() => setEditingFood(food)}
                >
                  <Pencil size={15} />
                </button>
                <button
                  type="button"
                  className="icon-button"
                  aria-label={`Delete ${food.name}`}
                  onClick={() =>
                    window.confirm(
                      `Delete “${food.name}”? Meals you logged stay.`,
                    ) && store.remove('food', food.id)
                  }
                >
                  <Trash2 size={15} />
                </button>
              </li>
            ))}
          </ul>
        ) : (
          <p className="hint">
            Add home dishes the way you make them. They show up first when you
            search.
          </p>
        )}
      </section>
      {adding && (
        <FoodPicker slot={adding} date={date} onClose={() => setAdding(null)} />
      )}
      {editingFood && (
        <FoodForm
          food={editingFood === 'new' ? null : editingFood}
          onClose={() => setEditingFood(null)}
        />
      )}
    </div>
  );
}
