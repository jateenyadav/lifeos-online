import { afterEach, beforeEach, describe, expect, test, vi } from 'vitest';
import { render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import Gym from '../gym/Gym.jsx';
import { appFixture, json } from './money-fixture.js';
import { createFakeGym } from '../dev/fake-gym.js';
import { createGymStore, mergeRecords, keyOf } from '../gym/sync.js';
import {
  CALM_LINE,
  OVER_LINE,
  lowIntakeLine,
  overTargetLine,
  prFlags,
} from '../gym/data.js';
import { addDays, dayKey, weekStreak } from '../gym/formulas.js';

const today = dayKey();
const yesterday = addDays(today, -1);
const year = new Date().getFullYear();
const user = { id: 'gym-tester', name: 'Test Person' };
const img = (name) => [`${name}/0.jpg`, `${name}/1.jpg`];
const library = {
  imageBase: 'https://cdn.example/ex/',
  exercises: [
    {
      id: 'Barbell_Bench_Press_-_Medium_Grip',
      name: 'Barbell Bench Press - Medium Grip',
      category: 'strength',
      equipment: 'barbell',
      level: 'beginner',
      primaryMuscles: ['chest'],
      secondaryMuscles: ['triceps'],
      instructions: ['Lie on the bench.', 'Press the bar up.'],
      images: img('Bench'),
    },
    {
      id: 'Barbell_Squat',
      name: 'Barbell Squat',
      category: 'strength',
      equipment: 'barbell',
      level: 'beginner',
      primaryMuscles: ['quadriceps'],
      secondaryMuscles: ['glutes'],
      instructions: ['Bar on your back.', 'Sit down and stand up.'],
      images: img('Squat'),
    },
    {
      id: 'Bodyweight_Squat',
      name: 'Bodyweight Squat',
      category: 'strength',
      equipment: 'body only',
      level: 'beginner',
      primaryMuscles: ['quadriceps'],
      secondaryMuscles: [],
      instructions: ['Stand tall.'],
      images: img('BwSquat'),
    },
    {
      id: 'Plank',
      name: 'Plank',
      category: 'strength',
      equipment: 'body only',
      level: 'beginner',
      primaryMuscles: ['abdominals'],
      secondaryMuscles: [],
      instructions: ['Hold.'],
      images: img('Plank'),
    },
  ],
};
const foods = {
  note: 'test',
  foods: [
    {
      id: 'in:roti_chapati_plain',
      name: 'Roti / chapati (plain)',
      group: 'Breads',
      serving: '1 medium',
      grams: 40,
      kcal: 105,
      proteinG: 3.1,
      carbsG: 18,
      fatG: 2.4,
    },
    {
      id: 'in:dal_tadka',
      name: 'Dal tadka',
      group: 'Dal & curry',
      serving: '1 bowl',
      grams: 200,
      kcal: 180,
      proteinG: 9,
      carbsG: 22,
      fatG: 6,
    },
  ],
};

let fixture;
let now = 1_000_000;
function put(col, id, data, updatedAt = now++) {
  fixture.gym.put({ col, id, updatedAt, deleted: false, data });
}
const uuid = (n) => `00000000-0000-4000-8000-${String(n).padStart(12, '0')}`;
const profile = (values = {}) =>
  put('profile', 'me', {
    sex: 'male',
    birthYear: year - 28,
    heightCm: 175,
    weightKg: 75,
    activity: 'moderate',
    goal: 'lose',
    stepGoal: 8000,
    gymDaysPerWeek: 3,
    units: 'kg',
    restSeconds: 90,
    nudge: 'firm',
    ...values,
  });
const meal = (n, date, kcal, extra = {}) =>
  put('meal', uuid(n), {
    date,
    time: '13:00',
    slot: 'lunch',
    foodId: 'in:dal_tadka',
    name: 'Dal tadka',
    qty: 1,
    kcal,
    proteinG: 20,
    carbsG: 30,
    fatG: 10,
    ...extra,
  });
const set = (reps, weightKg, extra = {}) => ({
  reps,
  weightKg,
  durationSec: null,
  distanceM: null,
  warmup: false,
  done: true,
  ...extra,
});
const session = (n, date, entries, extra = {}) =>
  put('session', uuid(n), {
    date,
    title: 'Push day',
    type: 'Strength',
    startedAt: `${date}T06:00:00.000Z`,
    endedAt: `${date}T07:00:00.000Z`,
    quick: false,
    note: '',
    entries,
    avgHr: null,
    maxHr: null,
    kcal: null,
    kcalSource: null,
    ...extra,
  });
const bench = 'Barbell_Bench_Press_-_Medium_Grip';
const show = (path = []) => render(<Gym user={user} path={path} />);

beforeEach(() => {
  window.history.replaceState({}, '', '/');
  fixture = appFixture();
  vi.stubGlobal(
    'fetch',
    vi.fn(async (url, options) => {
      const path = String(url);
      if (path.endsWith('/gym/exercises.json')) return json(library);
      if (path.endsWith('/gym/foods-in.json')) return json(foods);
      return fixture.fetch(url, options);
    }),
  );
  vi.spyOn(window, 'confirm').mockReturnValue(true);
});
afterEach(() => {
  vi.restoreAllMocks();
  vi.unstubAllGlobals();
});

describe('sync store', () => {
  const requester = (fake, log = []) =>
    vi.fn(async (body) => {
      log.push(structuredClone(body));
      const result = fake.handle(structuredClone(body));
      if (result.status !== 200)
        throw Object.assign(new Error(result.body.error), {
          status: result.status,
        });
      return result.body;
    });

  test('merge is last write wins', () => {
    const map = new Map();
    const rec = (updatedAt, title) => ({
      col: 'session',
      id: 'a',
      updatedAt,
      deleted: false,
      data: { title },
    });
    expect(mergeRecords(map, [rec(2000, 'local')])).toBe(1);
    expect(mergeRecords(map, [rec(1000, 'older')])).toBe(0);
    expect(map.get(keyOf('session', 'a')).data.title).toBe('local');
    expect(mergeRecords(map, [rec(3000, 'newer')])).toBe(1);
    expect(map.get(keyOf('session', 'a')).data.title).toBe('newer');
    mergeRecords(map, [{ ...rec(4000), deleted: true, data: undefined }]);
    expect(map.get(keyOf('session', 'a'))).toMatchObject({
      deleted: true,
      data: {},
    });
  });

  test('pulls every page with the cursor while `more` is true', async () => {
    const fake = createFakeGym({ pageSize: 2 });
    for (let i = 1; i <= 5; i++)
      fake.put({
        col: 'body',
        id: uuid(i),
        updatedAt: i,
        deleted: false,
        data: { date: today, weightKg: 70 + i, waistCm: null },
      });
    const log = [];
    const store = createGymStore({
      userId: 'paging',
      request: requester(fake, log),
      autoRetry: false,
    });
    await store.sync();
    expect(log.map((call) => call.cursor)).toEqual([0, 2, 4]);
    expect(store.list('body')).toHaveLength(5);
    expect(store.cursor).toBe(5);
    expect(store.getSnapshot()).toMatchObject({ status: 'idle', synced: true });
    store.dispose();
  });

  test('pushes edits as changes; the newer server copy wins; health is never sent', async () => {
    const fake = createFakeGym();
    fake.put({
      col: 'day',
      id: today,
      updatedAt: 5000,
      deleted: false,
      data: { gym: true, food: false, steps: false, note: 'from phone' },
    });
    const log = [];
    const store = createGymStore({
      userId: 'push',
      request: requester(fake, log),
      now: () => 1000,
      autoRetry: false,
    });
    expect(() => store.put('health', today, { steps: 1 })).toThrow(/health/);
    store.put('day', today, {
      gym: false,
      food: true,
      steps: false,
      note: 'old',
    });
    const id = store.put('meal', undefined, {
      date: today,
      time: '09:00',
      slot: 'breakfast',
      foodId: 'in:dal_tadka',
      name: 'Dal tadka',
      qty: 1,
      kcal: 180,
      proteinG: 9,
      carbsG: 22,
      fatG: 6,
    }).id;
    expect(id).toMatch(
      /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/,
    );
    await store.flush();
    const sent = log.flatMap((call) => call.changes);
    expect(sent.map((c) => c.col).sort()).toEqual(['day', 'meal']);
    expect(sent.every((c) => c.col !== 'health')).toBe(true);
    expect(sent[0]).toEqual(
      expect.objectContaining({
        updatedAt: expect.any(Number),
        deleted: false,
      }),
    );
    expect(fake.records.get(`meal:${id}`).data.kcal).toBe(180);
    expect(store.get('day', today).note).toBe('from phone');
    expect(store.outbox).toHaveLength(0);
    store.dispose();
  });

  test('a refused change is parked and the rest still sync', async () => {
    const fake = createFakeGym();
    const log = [];
    const request = vi.fn(async (body) => {
      log.push(structuredClone(body));
      const index = body.changes.findIndex((c) => c.data?.name === 'bad');
      if (index >= 0)
        throw Object.assign(new Error('Enter a name.'), {
          status: 400,
          body: { message: 'Enter a name.', index },
        });
      return fake.handle(structuredClone(body)).body;
    });
    const store = createGymStore({
      userId: 'parked',
      request,
      autoRetry: false,
    });
    const food = (name) => ({
      name,
      serving: '1 bowl',
      grams: null,
      kcal: 100,
      proteinG: 1,
      carbsG: 1,
      fatG: 1,
      barcode: null,
    });
    store.put('food', uuid(21), food('good one'));
    store.put('food', uuid(22), food('bad'));
    store.put('food', uuid(23), food('good two'));
    await store.flush();
    expect(log).toHaveLength(2);
    expect(log[1].changes.map((c) => c.id)).toEqual([uuid(21), uuid(23)]);
    expect(fake.records.has(`food:${uuid(21)}`)).toBe(true);
    expect(fake.records.has(`food:${uuid(23)}`)).toBe(true);
    expect(fake.records.has(`food:${uuid(22)}`)).toBe(false);
    // The local copy stays, and it is not resent.
    expect(store.get('food', uuid(22)).name).toBe('bad');
    expect(store.getSnapshot()).toMatchObject({
      status: 'idle',
      pending: 0,
      parked: [{ col: 'food', id: uuid(22), error: 'Enter a name.' }],
    });
    await store.sync();
    expect(log.at(-1).changes).toEqual([]);
    // Editing it again gives it a new try.
    store.put('food', uuid(22), food('fixed'));
    await store.flush();
    expect(store.parked).toEqual([]);
    expect(fake.records.get(`food:${uuid(22)}`).data.name).toBe('fixed');
    store.dispose();
  });

  test('the sync line shows a parked change as not synced', async () => {
    profile();
    meal(5, today, 100);
    const original = globalThis.fetch;
    vi.stubGlobal(
      'fetch',
      vi.fn(async (url, options) => {
        const body = options?.body ? JSON.parse(options.body) : null;
        const index = body?.changes?.findIndex((c) => c.col === 'day') ?? -1;
        if (String(url) === '/api/gym/sync' && index >= 0)
          return json({ message: 'Note is too long.', index }, 400);
        return original(url, options);
      }),
    );
    const interactions = userEvent.setup();
    show();
    await interactions.click(
      await screen.findByRole('button', { name: /Mark gym done today/ }),
    );
    const list = await screen.findByRole(
      'alert',
      { name: 'Not synced' },
      { timeout: 3000 },
    );
    expect(list).toHaveTextContent('Day not synced: Note is too long.');
    expect(
      screen.getByRole('button', { name: /Gym done today/ }),
    ).toHaveAttribute('aria-pressed', 'true');
  });

  test('keeps a local cache for a fast first paint', async () => {
    const fake = createFakeGym();
    const first = createGymStore({
      userId: 'cache',
      request: requester(fake),
      autoRetry: false,
    });
    first.put('body', uuid(9), { date: today, weightKg: 71, waistCm: null });
    first.persistNow();
    first.dispose();
    const second = createGymStore({
      userId: 'cache',
      request: vi.fn(() => new Promise(() => {})),
      autoRetry: false,
    });
    expect(second.getSnapshot().loaded).toBe(true);
    expect(second.list('body')[0].weightKg).toBe(71);
    expect(second.outbox).toHaveLength(1);
    second.dispose();
  });

  test('401 ends the session; a sleeping server gives a friendly retry line', async () => {
    const expired = vi.fn();
    const failing = createGymStore({
      userId: 'expired',
      request: vi.fn(async () => {
        throw Object.assign(new Error('Please sign in.'), { status: 401 });
      }),
      onExpired: expired,
      autoRetry: false,
    });
    await failing.sync();
    expect(expired).toHaveBeenCalledTimes(1);
    expect(failing.getSnapshot().status).toBe('error');
    const waking = createGymStore({
      userId: 'waking',
      request: vi.fn(async () => {
        throw Object.assign(new Error('Bad gateway'), { status: 502 });
      }),
      autoRetry: false,
    });
    await waking.sync();
    expect(waking.getSnapshot()).toMatchObject({ status: 'offline' });
    expect(waking.getSnapshot().error).toMatch(/waking up/);
    failing.dispose();
    waking.dispose();
  });
});

describe('food rules (§6)', () => {
  test('the calm low-intake line', () => {
    const base = { today, eaten: 900, mealCount: 2, bmr: 1500 };
    expect(lowIntakeLine({ ...base, date: yesterday, hour: 10 })).toBe(
      CALM_LINE,
    );
    expect(lowIntakeLine({ ...base, date: today, hour: 20 })).toBeNull();
    expect(lowIntakeLine({ ...base, date: today, hour: 21 })).toBe(CALM_LINE);
    expect(
      lowIntakeLine({ ...base, date: yesterday, hour: 10, mealCount: 0 }),
    ).toBeNull();
    expect(
      lowIntakeLine({ ...base, date: yesterday, hour: 10, eaten: 1600 }),
    ).toBeNull();
    expect(overTargetLine(2500, 2150)).toBe(OVER_LINE);
    expect(overTargetLine(2000, 2150)).toBeNull();
  });

  test('food screen: totals, protein, the over-target line and never "over budget"', async () => {
    const interactions = userEvent.setup();
    profile();
    meal(1, today, 2300);
    show(['food']);
    expect(await screen.findByTestId('food-eaten')).toHaveTextContent(
      '2,300 kcal',
    );
    expect(screen.getByTestId('food-target')).toHaveTextContent('2,150 kcal');
    expect(screen.getByTestId('food-protein')).toHaveTextContent(
      'Protein 20 g of 120 g (good range 90 to 150 g)',
    );
    expect(screen.getByText(OVER_LINE)).toBeInTheDocument();
    const text = document.body.textContent.toLowerCase();
    for (const banned of [
      'over budget',
      'cheat meal',
      'earn your food',
      'burn it off',
      'punish',
    ])
      expect(text).not.toContain(banned);

    await interactions.click(
      screen.getByRole('button', { name: 'Add to breakfast' }),
    );
    const sheet = await screen.findByRole('dialog', {
      name: 'Add to breakfast',
    });
    await interactions.type(within(sheet).getByRole('searchbox'), 'roti');
    await interactions.click(
      await within(sheet).findByRole('button', { name: /Roti \/ chapati/ }),
    );
    await interactions.click(
      within(sheet).getByRole('button', { name: /^More:/ }),
    );
    await interactions.click(
      within(sheet).getByRole('button', { name: /^More:/ }),
    );
    await interactions.click(
      within(sheet).getByRole('button', { name: 'Add Roti / chapati (plain)' }),
    );
    expect(screen.getByTestId('food-eaten')).toHaveTextContent('2,510 kcal');
    const breakfast = screen.getByRole('region', { name: 'Breakfast' });
    expect(
      within(breakfast).getByText('210 kcal · 6.2 g protein'),
    ).toBeInTheDocument();
  });

  test('the target never goes below the floor; a low past day gets the calm line', async () => {
    const interactions = userEvent.setup();
    profile({
      sex: 'female',
      weightKg: 50,
      heightCm: 155,
      activity: 'low',
      goal: 'lose',
    });
    meal(2, yesterday, 400);
    show(['food']);
    expect(await screen.findByTestId('food-target')).toHaveTextContent(
      'about 1,200 kcal',
    );
    expect(screen.queryByText(CALM_LINE)).not.toBeInTheDocument();
    await interactions.click(
      screen.getByRole('button', { name: 'Previous day' }),
    );
    expect(await screen.findByText(CALM_LINE)).toBeInTheDocument();
    // "Copy yesterday's" shows on today when yesterday had that slot.
    await interactions.click(screen.getByRole('button', { name: 'Next day' }));
    await interactions.click(
      screen.getByRole('button', { name: 'Copy yesterday’s lunch' }),
    );
    expect(screen.getByTestId('food-eaten')).toHaveTextContent('400 kcal');
  });
});

describe('workout', () => {
  test('logging a set updates volume and e1RM live, and a PR is celebrated once', async () => {
    const interactions = userEvent.setup();
    profile();
    session(1, yesterday, [
      { exerciseId: bench, note: '', sets: [set(8, 50), set(8, 50)] },
    ]);
    session(
      2,
      today,
      [
        {
          exerciseId: bench,
          note: '',
          sets: [set(null, null, { done: false })],
        },
      ],
      {
        title: 'Push again',
        startedAt: new Date().toISOString(),
        endedAt: null,
      },
    );
    show(['workout']);
    const card = await screen.findByRole('region', {
      name: 'Barbell Bench Press - Medium Grip',
    });
    await interactions.click(
      within(card).getByRole('button', { name: 'Same as last time' }),
    );
    const reps = within(card).getByLabelText(
      'Barbell Bench Press - Medium Grip set 1 reps',
    );
    const weight = within(card).getByLabelText(
      'Barbell Bench Press - Medium Grip set 1 weight in kg',
    );
    expect(reps).toHaveValue(8);
    expect(weight).toHaveValue(50);
    expect(within(card).getAllByRole('row')).toHaveLength(3);
    await interactions.clear(weight);
    await interactions.type(weight, '60');
    expect(screen.getByTestId('volume-0')).toHaveTextContent('Volume 0 kg');
    await interactions.click(
      within(card).getByLabelText(
        'Barbell Bench Press - Medium Grip set 1 done',
      ),
    );
    expect(screen.getByTestId('volume-0')).toHaveTextContent('Volume 480 kg');
    expect(screen.getByTestId('session-volume')).toHaveTextContent('480 kg');
    const row = within(card).getAllByRole('row')[1];
    expect(row).toHaveTextContent('76');
    expect(within(row).getByText('PR')).toBeInTheDocument();
    expect(
      screen.getByText(
        'New personal best on Barbell Bench Press - Medium Grip: 8 × 60 kg!',
      ),
    ).toBeInTheDocument();
    // A warm-up never counts.
    await interactions.click(
      within(card).getByLabelText(
        'Barbell Bench Press - Medium Grip set 2 warm-up',
      ),
    );
    expect(screen.getByTestId('volume-0')).toHaveTextContent('Volume 480 kg');
    await interactions.click(
      screen.getByRole('button', { name: 'Finish session' }),
    );
    expect(
      await screen.findByRole('button', { name: 'Start session' }),
    ).toBeInTheDocument();
    expect(
      screen.getByRole('button', { name: /Edit Push again/ }),
    ).toBeInTheDocument();
  });

  test('prFlags compares with earlier sessions and earlier sets', () => {
    const store = createGymStore({
      userId: 'pr',
      request: vi.fn(),
      autoRetry: false,
    });
    store.put('session', uuid(1), {
      date: yesterday,
      startedAt: null,
      entries: [{ exerciseId: bench, sets: [set(5, 60)] }],
    });
    const current = {
      id: uuid(2),
      date: today,
      startedAt: null,
      entries: [
        { exerciseId: bench, sets: [set(5, 62.5), set(5, 62.5), set(3, 70)] },
      ],
    };
    expect(prFlags(store, current, 0)).toEqual([true, false, true]);
    store.dispose();
  });

  test('quick session starts with the body-weight list and a 10-minute timer', async () => {
    const interactions = userEvent.setup();
    show();
    await interactions.click(
      await screen.findByRole('button', { name: 'Quick session (10 min)' }),
    );
    expect(window.location.hash).toBe('#gym/workout');
    render(<Gym user={user} path={['workout']} />);
    expect(
      await screen.findByRole('timer', { name: 'Quick session timer' }),
    ).toHaveTextContent(/left/);
    expect(
      await screen.findByRole('region', { name: 'Bodyweight Squat' }),
    ).toBeInTheDocument();
  });
});

describe('today, exercises and calendar', () => {
  test('today shows the steps prompt without health data and the eaten total', async () => {
    profile({ nudge: 'firm' });
    meal(3, today, 500);
    show();
    expect(
      await screen.findByText(/Connect your watch in the LifeOS phone app/),
    ).toBeInTheDocument();
    expect(screen.getByTestId('eaten')).toHaveTextContent('500 kcal');
    expect(
      screen.getByRole('button', { name: /Mark gym done today/ }),
    ).toHaveAttribute('aria-pressed', 'false');
  });

  test('exercise library: search, detail with both pictures, and create', async () => {
    const interactions = userEvent.setup();
    show(['exercises']);
    const grid = await screen.findByRole('list', { name: 'Exercises' });
    await waitFor(() =>
      expect(within(grid).getAllByRole('listitem')).toHaveLength(4),
    );
    await interactions.type(screen.getByRole('searchbox'), 'squat');
    expect(within(grid).getAllByRole('listitem')).toHaveLength(2);
    await interactions.click(
      within(grid).getByRole('button', { name: /^Barbell Squat/ }),
    );
    const sheet = await screen.findByRole('dialog', { name: 'Barbell Squat' });
    expect(
      within(sheet).getByAltText('Barbell Squat, start position'),
    ).toHaveAttribute('src', 'https://cdn.example/ex/Squat/0.jpg');
    expect(
      within(sheet).getByAltText('Barbell Squat, end position'),
    ).toBeInTheDocument();
    expect(
      within(sheet).getByText('Sit down and stand up.'),
    ).toBeInTheDocument();
    await interactions.click(
      within(sheet).getByRole('button', { name: 'Close' }),
    );
    await interactions.click(
      screen.getByRole('button', { name: 'Create exercise' }),
    );
    const form = await screen.findByRole('dialog', { name: 'Create exercise' });
    await interactions.type(
      within(form).getByLabelText('Name'),
      'Sandbag squat',
    );
    await interactions.click(
      within(form).getByRole('button', { name: 'Save exercise' }),
    );
    expect(
      await within(grid).findByRole('button', { name: /Sandbag squat/ }),
    ).toHaveTextContent('Mine');
  });

  test('calendar shows the week streak, gym days this month and a day sheet', async () => {
    const interactions = userEvent.setup();
    profile({ gymDaysPerWeek: 1 });
    const days = [today, addDays(today, -7), addDays(today, -14)];
    days.forEach((date, i) =>
      session(10 + i, date, [
        { exerciseId: bench, note: '', sets: [set(5, 60)] },
      ]),
    );
    put('day', today, {
      gym: false,
      food: true,
      steps: false,
      note: 'Good one',
    });
    show(['calendar']);
    const expected = weekStreak(new Set(days), 1, today);
    expect(await screen.findByTestId('week-streak')).toHaveTextContent(
      `${expected} week`,
    );
    expect(screen.getByTestId('month-days')).toHaveTextContent(
      String(days.filter((d) => d.startsWith(today.slice(0, 7))).length),
    );
    await interactions.click(
      screen.getByRole('button', {
        name: /gym done, ate properly, has a note/,
      }),
    );
    const sheet = await screen.findByRole('dialog');
    expect(within(sheet).getByText('Push day')).toBeInTheDocument();
    expect(within(sheet).getByLabelText('Note for the day')).toHaveValue(
      'Good one',
    );
  });

  test('settings: goal picker says "Lose slowly" and updates the target', async () => {
    const interactions = userEvent.setup();
    profile({ goal: 'maintain' });
    show(['settings']);
    const goal = await screen.findByRole('group', { name: 'Choose a goal' });
    expect(
      within(goal).getByRole('button', { name: 'Lose slowly' }),
    ).toBeInTheDocument();
    expect(within(goal).queryByText(/cut/i)).not.toBeInTheDocument();
    expect(screen.getByTestId('settings-target')).toHaveTextContent(
      '2,650 kcal',
    );
    await interactions.click(
      within(goal).getByRole('button', { name: 'Lose slowly' }),
    );
    expect(screen.getByTestId('settings-target')).toHaveTextContent(
      '2,150 kcal',
    );
    await interactions.click(
      screen.getByRole('button', { name: 'Save settings' }),
    );
    expect(
      await screen.findByText('Saved. Your targets are updated.'),
    ).toBeInTheDocument();
  });
});
