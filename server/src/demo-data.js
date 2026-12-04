import { validate } from './workspaces.js';
import { randomUUID } from 'node:crypto';
import { createMoneyService } from './money/service.js';
import { parseChange } from './gym/schemas.js';

/** Dates relative to today, so the demo always looks current. */
const day = (offset) => {
  const d = new Date(Date.now() + offset * 86400000);
  return d.toISOString().slice(0, 10);
};

/** Sample records for a fresh "Try the demo" account. Validated exactly like user input. */
export function demoRecords() {
  return {
    notes: [
      {
        title: 'Plan the weekend trip to Jaipur',
        body: 'Book train tickets\nShortlist 2 hotels\nAsk Priya about dates',
        tag: 'Travel',
        pinned: true,
      },
      {
        title: 'Pay electricity bill',
        kind: 'reminder',
        dueDate: day(2),
        tag: 'Bills',
      },
      { title: 'Call mom', kind: 'reminder', dueDate: day(0), tag: 'Family' },
      {
        title: 'Book ideas',
        body: 'Atomic Habits\nDeep Work\nThe Psychology of Money',
        tag: 'Personal',
      },
    ],
    workouts: [
      {
        title: 'Morning run',
        date: day(0),
        type: 'Cardio',
        duration: 30,
        exercises: '5 km easy pace',
        effort: 'Moderate',
      },
      {
        title: 'Upper body',
        date: day(-1),
        type: 'Strength',
        duration: 45,
        exercises: 'Bench press 3x8\nRows 3x10\nShoulder press 3x10',
        effort: 'Hard',
      },
      {
        title: 'Yoga',
        date: day(-3),
        type: 'Mobility',
        duration: 25,
        exercises: 'Sun salutations, hip openers',
        effort: 'Easy',
      },
      {
        title: 'Leg day',
        date: day(-4),
        type: 'Strength',
        duration: 50,
        exercises: 'Squats 4x6\nLunges 3x10\nCalf raises',
        effort: 'Hard',
      },
    ],
    routines: [
      {
        title: 'Drink 8 glasses of water',
        category: 'Water',
        time: 'Anytime',
        days: [0, 1, 2, 3, 4, 5, 6],
      },
      {
        title: 'Vitamin D',
        category: 'Medicine',
        time: 'Morning',
        days: [1, 3, 5],
      },
      {
        title: 'Night skin care',
        category: 'Skin care',
        time: 'Evening',
        days: [0, 1, 2, 3, 4, 5, 6],
      },
    ],
  };
}

/**
 * Money v2 sample data. It tells one story end to end: Rohan's add-on card. The old khata says I
 * owe Rohan ₹25,000 (opening balance); a ₹12,450 work flight paid on his add-on card adds "I owe
 * Rohan" by itself and waits as a reimbursement claim for the office to pay back.
 */
export async function seedMoneyDemo(money, userId, now = new Date()) {
  const service = createMoneyService({ store: money, now: () => now });
  const at = (offset) =>
    new Date(now.getTime() + offset * 86400000).toISOString().slice(0, 10);
  const account = async (values) =>
    (await service.createAccount(userId, values)).id;
  const bank = await account({
    name: 'HDFC Savings',
    type: 'savings',
    bank: 'HDFC Bank',
    last4: '4821',
    openingMinor: 6500000,
  });
  const card = await account({
    name: 'Axis Credit Card',
    type: 'credit_card',
    bank: 'Axis Bank',
    last4: '7712',
    creditLimitMinor: 15000000,
    statementDay: 5,
  });
  const addOn = await account({
    name: "Rohan's add-on card",
    type: 'credit_card',
    bank: 'HDFC Bank',
    last4: '9191',
    ownerName: 'Rohan',
  });
  await service.saveImport(userId, {
    today: at(-45),
    people: [
      {
        name: 'Rohan',
        tag: 'Pune',
        choice: 'totalOnly',
        plusTheyOwe: false,
        lines: [],
        statedMinor: 2500000,
      },
      {
        name: 'Dadaji',
        choice: 'lines',
        plusTheyOwe: false,
        lines: [
          { signedMinor: 6000000, note: 'kept with me', date: at(-200) },
          { signedMinor: -1500000, note: 'sent for the car', date: at(-120) },
        ],
      },
    ],
  });
  const add = async (values) =>
    (
      await service.addTxn(userId, {
        channel: 'UPI',
        accountId: bank,
        ...values,
      })
    ).txn;
  await add({
    date: at(-20),
    amountMinor: 8500000,
    direction: 'credit',
    title: 'Salary',
    category: 'Salary',
    channel: 'NetBanking',
  });
  for (const offset of [-90, -60, -30, 0])
    await add({
      date: at(offset),
      amountMinor: 64900,
      direction: 'debit',
      title: 'Netflix',
      category: 'Entertainment',
      channel: 'Card',
      accountId: card,
    });
  await add({
    date: at(-2),
    amountMinor: 128050,
    direction: 'debit',
    title: 'Big Basket',
    category: 'Groceries',
  });
  await add({
    date: at(-3),
    amountMinor: 50000,
    direction: 'debit',
    title: 'Metro card recharge',
    category: 'Travel',
  });
  await add({
    date: at(-5),
    amountMinor: 185000,
    direction: 'debit',
    title: 'Electricity bill',
    category: 'Bills',
  });
  await add({
    date: at(-6),
    amountMinor: 200000,
    direction: 'debit',
    title: 'Indian Oil',
    category: 'Fuel',
    channel: 'Card',
    accountId: card,
  });
  await add({
    date: at(-10),
    amountMinor: 349900,
    direction: 'debit',
    title: 'Running shoes',
    category: 'Shopping',
    channel: 'Card',
    accountId: card,
  });
  const dinner = await add({
    date: at(-1),
    amountMinor: 90000,
    direction: 'debit',
    title: 'Dinner with Rahul and Priya',
    category: 'Food',
  });
  await service.applyPeer(userId, dinner.id, {
    peerTag: 'split',
    splitPeople: 3,
    contactName: 'Rahul',
  });
  const lent = await add({
    date: at(-8),
    amountMinor: 150000,
    direction: 'debit',
    title: 'Rahul',
    counterparty: 'Rahul',
  });
  await service.applyPeer(userId, lent.id, {
    peerTag: 'lent',
    contactName: 'Rahul',
  });
  const later = await add({
    date: at(-7),
    amountMinor: 30000,
    direction: 'debit',
    title: 'Amit Sharma',
    counterparty: 'Amit Sharma',
  });
  await service.applyPeer(userId, later.id, { peerTag: 'left' });
  // Rohan's add-on card: the app writes "I owe Rohan" for each spend by itself.
  const flight = await add({
    date: at(-4),
    amountMinor: 1245000,
    direction: 'debit',
    title: 'IndiGo (work trip)',
    category: 'Travel',
    channel: 'Card',
    accountId: addOn,
  });
  await service.claim(userId, flight.id);
  await add({
    date: at(-1),
    amountMinor: 42000,
    direction: 'debit',
    title: 'Swiggy',
    category: 'Food',
    channel: 'Card',
    accountId: addOn,
  });
  // A phone capture the app was not sure about: waits in Review.
  await service.ingest(userId, [
    {
      sourceKey: `demo:${userId}:review`,
      source: 'sms',
      date: at(0),
      time: '09:15',
      amountMinor: 25000,
      direction: 'debit',
      title: 'UPI payment',
      channel: 'UPI',
      bank: 'HDFC Bank',
      last4: '4821',
      confidence: 0.5,
    },
  ]);
  const month = at(0).slice(0, 7);
  await service.putBudget(userId, {
    month,
    category: '*',
    limitMinor: 4000000,
  });
  await service.putBudget(userId, {
    month,
    category: 'Food',
    limitMinor: 600000,
  });
  await money.markMigrated(userId);
}

/** Made-up gym history for the demo: a profile, a routine, a week of sessions, meals and ticks. */
export function gymDemoChanges(now = new Date()) {
  const at = (offset) =>
    new Date(now.getTime() + offset * 86400000).toISOString().slice(0, 10);
  const instant = (offset, hour, minute = 0) => {
    const value = new Date(`${at(offset)}T00:00:00Z`);
    value.setUTCHours(hour, minute);
    return value.toISOString();
  };
  const updatedAt = now.getTime();
  const change = (col, id, data) => ({
    col,
    id,
    updatedAt,
    deleted: false,
    data,
  });
  const work = (reps, weightKg, warmup = false) => ({
    reps,
    weightKg,
    durationSec: null,
    distanceM: null,
    warmup,
    done: true,
  });
  const session = (offset, title, entries, extra = {}) =>
    change('session', randomUUID(), {
      date: at(offset),
      title,
      type: 'Strength',
      startedAt: instant(offset, 12, 30),
      endedAt: instant(offset, 13, 25),
      quick: false,
      note: '',
      entries,
      avgHr: null,
      maxHr: null,
      kcal: 190,
      kcalSource: 'met',
      ...extra,
    });
  const food = {
    'in:dal_tadka': ['Dal tadka', 180, 9, 22, 6],
    'in:roti_chapati_plain': ['Roti / chapati (plain)', 105, 3.1, 18, 2.4],
    'in:steamed_rice': ['Steamed rice', 205, 4.2, 45, 0.4],
    'in:poha': ['Poha', 250, 5, 40, 8],
    'in:paneer_bhurji': ['Paneer bhurji', 280, 16, 7, 21],
    'in:curd_dahi': ['Curd / dahi', 95, 5.2, 7, 5],
    'in:banana': ['Banana', 105, 1.3, 27, 0.4],
  };
  const round = (value) => Math.round(value * 10) / 10;
  const meal = (offset, time, slot, foodId, qty) => {
    const [name, kcal, proteinG, carbsG, fatG] = food[foodId];
    return change('meal', randomUUID(), {
      date: at(offset),
      time,
      slot,
      foodId,
      name,
      qty,
      kcal: round(kcal * qty),
      proteinG: round(proteinG * qty),
      carbsG: round(carbsG * qty),
      fatG: round(fatG * qty),
    });
  };
  const day = (offset, values) =>
    change('day', at(offset), {
      gym: false,
      food: false,
      steps: false,
      note: '',
      ...values,
    });
  const health = (offset, steps) =>
    change('health', at(offset), {
      steps,
      activeKcal: null,
      totalKcal: null,
      avgHr: null,
      restingHr: null,
      maxHr: null,
      distanceM: Math.round(steps * 0.75),
      source: 'phone',
      syncedAt: instant(offset, 20),
    });
  const squat = (top) => ({
    exerciseId: 'Barbell_Squat',
    note: '',
    sets: [work(8, 40, true), work(5, top), work(5, top), work(5, top)],
  });
  const bench = (top) => ({
    exerciseId: 'Barbell_Bench_Press_-_Medium_Grip',
    note: '',
    sets: [work(8, 30, true), work(6, top), work(6, top), work(5, top)],
  });
  const pullups = {
    exerciseId: 'Pullups',
    note: 'Slow on the way down.',
    sets: [work(6, 0), work(5, 0), work(4, 0)],
  };
  return [
    change('profile', 'me', {
      sex: 'male',
      birthYear: now.getFullYear() - 27,
      heightCm: 174,
      weightKg: 71.5,
      activity: 'moderate',
      goal: 'gain',
      stepGoal: 8000,
      gymDaysPerWeek: 4,
      units: 'kg',
      restSeconds: 90,
      nudge: 'firm',
    }),
    change('template', randomUUID(), {
      name: 'Full body A',
      items: [
        { exerciseId: 'Barbell_Squat', sets: 3, reps: 5, weightKg: 60 },
        {
          exerciseId: 'Barbell_Bench_Press_-_Medium_Grip',
          sets: 3,
          reps: 6,
          weightKg: 45,
        },
        { exerciseId: 'Pullups', sets: 3, reps: 6, weightKg: null },
      ],
    }),
    session(-6, 'Full body A', [squat(57.5), bench(42.5), pullups]),
    session(-4, 'Full body A', [squat(60), bench(45), pullups]),
    session(-1, 'Full body A', [squat(62.5), bench(45), pullups], {
      note: 'Squat felt strong today.',
    }),
    change('session', randomUUID(), {
      date: at(-3),
      title: 'Quick session',
      type: 'Other',
      startedAt: instant(-3, 14),
      endedAt: instant(-3, 14, 10),
      quick: true,
      note: '',
      entries: [
        {
          exerciseId: 'Bodyweight_Squat',
          note: '',
          sets: [work(20, null), work(20, null)],
        },
        { exerciseId: 'Pushups', note: '', sets: [work(12, null)] },
      ],
      avgHr: null,
      maxHr: null,
      kcal: 41,
      kcalSource: 'met',
    }),
    meal(-1, '08:30', 'breakfast', 'in:poha', 1),
    meal(-1, '08:35', 'breakfast', 'in:banana', 1),
    meal(-1, '13:30', 'lunch', 'in:dal_tadka', 1),
    meal(-1, '13:30', 'lunch', 'in:roti_chapati_plain', 3),
    meal(-1, '13:35', 'lunch', 'in:curd_dahi', 1),
    meal(-1, '20:30', 'dinner', 'in:paneer_bhurji', 1),
    meal(-1, '20:30', 'dinner', 'in:roti_chapati_plain', 2),
    meal(0, '08:45', 'breakfast', 'in:poha', 1),
    meal(0, '13:15', 'lunch', 'in:dal_tadka', 1),
    meal(0, '13:15', 'lunch', 'in:steamed_rice', 1),
    day(-6, { gym: true, food: true }),
    day(-4, { gym: true, steps: true }),
    day(-3, { gym: true, note: 'Busy day, did the 10-minute version.' }),
    day(-1, { gym: true, food: true, steps: true }),
    health(-2, 6400),
    health(-1, 9100),
    health(0, 3200),
    change('body', randomUUID(), { date: at(-7), weightKg: 71.2, waistCm: 80 }),
    change('body', randomUUID(), {
      date: at(0),
      weightKg: 71.5,
      waistCm: null,
    }),
  ];
}

export async function seedGymDemo(gym, userId, now = new Date()) {
  // Validated exactly like a sync from the phone.
  await gym.apply(
    userId,
    gymDemoChanges(now).map((change, index) => parseChange(change, index)),
  );
}

export async function seedDemo(store, userId, money, gym) {
  const records = demoRecords();
  for (const [collection, rows] of Object.entries(records)) {
    for (const row of rows)
      await store.create(collection, userId, validate(collection, row));
  }
  if (money) await seedMoneyDemo(money, userId);
  if (gym) await seedGymDemo(gym, userId);
}
