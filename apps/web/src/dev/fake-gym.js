/**
 * An in-memory fake of POST /api/gym/sync (docs/GYM.md §4).
 * Used by the tests (through a fake fetch) and by the dev mock server (MOCK_API=1).
 * Demo data is made up: no real names, weights or notes (the repo is public).
 */

const pad = (n) => String(n).padStart(2, '0');
const dayKey = (date) =>
  `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
const addDays = (key, days) => {
  const date = new Date(`${key}T12:00:00`);
  date.setDate(date.getDate() + days);
  return dayKey(date);
};
const cols = [
  'profile',
  'exercise',
  'template',
  'session',
  'food',
  'meal',
  'day',
  'health',
  'body',
];

export function createFakeGym({
  seed = false,
  today = dayKey(new Date()),
  pageSize = 1000,
} = {}) {
  const records = new Map();
  let seq = 0;
  const save = (record) => {
    seq += 1;
    records.set(`${record.col}:${record.id}`, { ...record, seq });
  };

  function handle(body, { client } = {}) {
    const changes = Array.isArray(body?.changes) ? body.changes : [];
    if (changes.length > 500)
      return { status: 400, body: { error: 'Too many changes.', index: 500 } };
    for (const [index, change] of changes.entries()) {
      const bad =
        !change ||
        !cols.includes(change.col) ||
        typeof change.id !== 'string' ||
        !change.id ||
        typeof change.updatedAt !== 'number' ||
        (!change.deleted && (typeof change.data !== 'object' || !change.data));
      if (bad)
        return { status: 400, body: { error: 'Invalid change.', index } };
      if (change.col === 'health' && client !== 'mobile')
        return {
          status: 400,
          body: { error: 'Health data comes from the phone.', index },
        };
    }
    for (const change of changes) {
      const stored = records.get(`${change.col}:${change.id}`);
      if (stored && stored.updatedAt >= change.updatedAt) continue; // a tie keeps the stored one
      save({
        col: change.col,
        id: change.id,
        updatedAt: change.updatedAt,
        deleted: Boolean(change.deleted),
        data: change.deleted ? {} : change.data,
      });
    }
    const cursor = Number(body?.cursor) || 0;
    const newer = [...records.values()]
      .filter((record) => record.seq > cursor)
      .sort((a, b) => a.seq - b.seq);
    const page = newer.slice(0, pageSize);
    return {
      status: 200,
      body: {
        cursor: page.length ? page.at(-1).seq : cursor,
        more: newer.length > page.length,
        changes: page.map((record) => ({
          col: record.col,
          id: record.id,
          updatedAt: record.updatedAt,
          deleted: record.deleted,
          data: record.data,
        })),
      },
    };
  }

  if (seed) for (const record of demoRecords(today)) save(record);
  return { handle, records, put: save };
}

/** A small made-up week of training, food and steps. */
export function demoRecords(today) {
  const now = Date.now();
  const at = (key, time) => new Date(`${key}T${time}:00`).toISOString();
  const out = [];
  const add = (col, id, data) =>
    out.push({ col, id, updatedAt: now - 60000, deleted: false, data });
  add('profile', 'me', {
    sex: null,
    birthYear: 1998,
    heightCm: 172,
    weightKg: 70,
    activity: 'light',
    goal: 'maintain',
    stepGoal: 8000,
    gymDaysPerWeek: 3,
    units: 'kg',
    restSeconds: 90,
    nudge: 'firm',
  });
  const set = (reps, weightKg, warmup = false) => ({
    reps,
    weightKg,
    durationSec: null,
    distanceM: null,
    warmup,
    done: true,
  });
  const sessions = [
    [
      -6,
      'Push day',
      [
        [
          'Barbell_Bench_Press_-_Medium_Grip',
          [set(10, 20, true), set(8, 50), set(8, 50), set(6, 52.5)],
        ],
        ['Standing_Military_Press', [set(8, 30), set(8, 30)]],
      ],
    ],
    [
      -4,
      'Leg day',
      [
        [
          'Barbell_Squat',
          [set(8, 20, true), set(6, 60), set(6, 60), set(5, 62.5)],
        ],
      ],
    ],
    [
      -2,
      'Pull day',
      [
        ['Wide-Grip_Lat_Pulldown', [set(10, 40), set(10, 40), set(8, 45)]],
        ['Seated_Cable_Rows', [set(10, 35), set(10, 35)]],
      ],
    ],
    [
      -1,
      'Push day',
      [
        [
          'Barbell_Bench_Press_-_Medium_Grip',
          [set(10, 20, true), set(8, 52.5), set(7, 52.5), set(6, 55)],
        ],
        ['Pushups', [set(15, null), set(12, null)]],
      ],
    ],
  ];
  sessions.forEach(([offset, title, entries], index) => {
    const date = addDays(today, offset);
    add('session', `00000000-0000-4000-8000-00000000000${index + 1}`, {
      date,
      title,
      type: 'Strength',
      startedAt: at(date, '18:30'),
      endedAt: at(date, '19:20'),
      quick: false,
      note: '',
      entries: entries.map(([exerciseId, sets]) => ({
        exerciseId,
        note: '',
        sets,
      })),
      avgHr: null,
      maxHr: null,
      kcal: null,
      kcalSource: null,
    });
  });
  add('template', '00000000-0000-4000-8000-0000000000a1', {
    name: 'Push day',
    items: [
      {
        exerciseId: 'Barbell_Bench_Press_-_Medium_Grip',
        sets: 3,
        reps: 8,
        weightKg: 50,
      },
      { exerciseId: 'Standing_Military_Press', sets: 3, reps: 8, weightKg: 30 },
      { exerciseId: 'Pushups', sets: 2, reps: 12, weightKg: null },
    ],
  });
  for (let offset = -13; offset <= 0; offset++) {
    const date = addDays(today, offset);
    const steps = offset === 0 ? 5240 : 5200 + ((-offset * 1373) % 5600);
    add('health', date, {
      steps,
      activeKcal: null,
      totalKcal: null,
      avgHr: null,
      restingHr: 62,
      maxHr: null,
      distanceM: Math.round(steps * 0.75),
      source: 'health_connect',
      syncedAt: new Date(now).toISOString(),
    });
  }
  const meal = (
    offset,
    slot,
    time,
    name,
    foodId,
    qty,
    kcal,
    proteinG,
    carbsG,
    fatG,
    n,
  ) =>
    add('meal', `00000000-0000-4000-8000-000000000${100 + n}`, {
      date: addDays(today, offset),
      time,
      slot,
      foodId,
      name,
      qty,
      kcal: kcal * qty,
      proteinG: Math.round(proteinG * qty * 10) / 10,
      carbsG: Math.round(carbsG * qty * 10) / 10,
      fatG: Math.round(fatG * qty * 10) / 10,
    });
  let n = 0;
  for (const offset of [-2, -1, 0]) {
    meal(
      offset,
      'breakfast',
      '08:30',
      'Poha',
      'in:poha',
      1,
      250,
      5,
      45,
      6,
      n++,
    );
    meal(
      offset,
      'breakfast',
      '08:35',
      'Boiled egg',
      'in:boiled_egg',
      2,
      78,
      6.3,
      0.6,
      5.3,
      n++,
    );
    meal(
      offset,
      'lunch',
      '13:30',
      'Dal tadka',
      'in:dal_tadka',
      1,
      180,
      9,
      22,
      6,
      n++,
    );
    meal(
      offset,
      'lunch',
      '13:31',
      'Roti / chapati (plain)',
      'in:roti_chapati_plain',
      3,
      105,
      3.1,
      18,
      2.4,
      n++,
    );
    if (offset < 0)
      meal(
        offset,
        'dinner',
        '20:30',
        'Chicken curry',
        'in:chicken_curry',
        1,
        300,
        25,
        8,
        18,
        n++,
      );
  }
  add('day', addDays(today, -1), {
    gym: true,
    food: true,
    steps: false,
    note: 'Felt strong on bench.',
  });
  add('body', '00000000-0000-4000-8000-0000000000b1', {
    date: addDays(today, -7),
    weightKg: 70.4,
    waistCm: null,
  });
  add('body', '00000000-0000-4000-8000-0000000000b2', {
    date: addDays(today, -1),
    weightKg: 70.1,
    waistCm: null,
  });
  return out;
}
