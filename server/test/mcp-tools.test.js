/** What AI tools save and read, checked through a real AI client (docs/CONNECT_AI.md). */
import assert from 'node:assert/strict';
import { after, before, describe, test } from 'node:test';
import { addDays, monthOf } from '../src/money/dates.js';
import { connectFixture, dayBack, today } from './support/connect-fixture.js';
import { systemUid } from './support/money-fixture.js';

const names = (rows) => rows.map((row) => row.title);

describe('notes, reminders and routines', () => {
  let app;
  let ai;
  before(async () => {
    app = await connectFixture();
    ai = await app.ai();
  });
  after(() => app.close());

  test('a note is saved, found, read in full, added to and changed', async () => {
    const { saved } = await ai('add_note', {
      title: 'Shopping list',
      text: 'eggs',
      tag: 'Home',
    });
    assert.deepEqual(
      [saved.kind, saved.title, saved.text, saved.tag],
      ['note', 'Shopping list', 'eggs', 'Home'],
    );
    await ai('append_to_note', { id: saved.id, text: 'milk' });
    assert.equal((await ai('get_note', { id: saved.id })).text, 'eggs\nmilk');
    const { changed } = await ai('update_note', {
      id: saved.id,
      title: 'Groceries',
      pinned: true,
    });
    assert.deepEqual(changed, {
      title: { from: 'Shopping list', to: 'Groceries' },
      pinned: { from: false, to: true },
    });
    const found = await ai('search_notes', { query: 'MILK home' });
    assert.deepEqual(names(found.notes), ['Groceries']);
    assert.equal((await ai('search_notes', { query: 'milk office' })).found, 0);
    // The website sees exactly the same note.
    const site = (await app.site(0, 'get', '/workspaces').expect(200)).body;
    assert.equal(site.notes[0].body, 'eggs\nmilk');
  });

  test('long text is cut in lists and whole in get_note', async () => {
    const { saved } = await ai('add_note', {
      title: 'Long',
      text: 'a'.repeat(9999),
    });
    assert.equal(saved.textCut, true);
    assert.equal((await ai('get_note', { id: saved.id })).text.length, 9999);
    assert.match(
      await ai.fails('append_to_note', { id: saved.id, text: 'bb' }),
      /full/,
    );
  });

  test('a reminder can be late, due, finished, opened again and turned into a note', async () => {
    const late = (
      await ai('add_reminder', { title: 'Pay rent', dueDate: dayBack(2) })
    ).saved;
    await ai('add_reminder', { title: 'Call Mom at 6 pm', dueDate: today() });
    await ai('add_reminder', {
      title: 'Dentist',
      dueDate: addDays(today(), 5),
    });
    await ai('add_reminder', { title: 'Far', dueDate: addDays(today(), 60) });
    let day = await ai('get_today');
    assert.deepEqual(names(day.reminders.late), ['Pay rent']);
    assert.deepEqual(names(day.reminders.today), ['Call Mom at 6 pm']);
    assert.deepEqual(names(day.reminders.next7Days), ['Dentist']);

    await ai('complete_reminder', { id: late.id });
    day = await ai('get_today');
    assert.deepEqual(day.reminders.late, []);
    assert.deepEqual(
      names((await ai('search_notes', { status: 'done' })).notes),
      ['Pay rent'],
    );
    await ai('complete_reminder', { id: late.id, done: false });
    assert.equal((await ai('get_today')).reminders.late.length, 1);

    const plain = await ai('update_note', { id: late.id, dueDate: null });
    assert.equal(plain.saved.kind, 'note');
    assert.match(
      await ai.fails('complete_reminder', { id: late.id }),
      /not a reminder/,
    );
    assert.match(
      await ai.fails('update_note', { id: late.id, done: true }),
      /Only a reminder/,
    );
    const due = await ai('search_notes', {
      kind: 'reminder',
      dueFrom: today(),
      dueTo: addDays(today(), 7),
    });
    assert.deepEqual(names(due.notes).sort(), ['Call Mom at 6 pm', 'Dentist']);
  });

  test('a routine is added, ticked, counted in the streak, unticked and changed', async () => {
    const { saved } = await ai('add_routine', {
      title: 'Vitamin D',
      category: 'Medicine',
      time: 'Morning',
    });
    assert.deepEqual(
      [saved.days, saved.dueToday, saved.doneToday, saved.streak],
      ['every day', true, false, 0],
    );
    for (const days of [2, 1])
      await ai('tick_routine', { id: saved.id, date: dayBack(days) });
    assert.equal((await ai('list_routines')).routines[0].streak, 2);
    const ticked = await ai('tick_routine', { id: saved.id });
    assert.deepEqual([ticked.saved.doneToday, ticked.saved.streak], [true, 3]);
    assert.deepEqual((await ai('get_today')).routines, {
      done: 1,
      due: 1,
      list: [
        {
          id: saved.id,
          title: 'Vitamin D',
          time: 'Morning',
          done: true,
          streak: 3,
        },
      ],
    });
    // Ticking twice is the same as once.
    await ai('tick_routine', { id: saved.id });
    assert.equal(
      app.workspaces._rows.find((row) => row.id === saved.id).completedDates
        .length,
      3,
    );
    await ai('tick_routine', { id: saved.id, done: false });
    assert.equal((await ai('get_today')).routines.done, 0);
    assert.match(
      await ai.fails('tick_routine', {
        id: saved.id,
        date: addDays(today(), 1),
      }),
      /not come yet/,
    );
    const { changed } = await ai('update_routine', {
      id: saved.id,
      days: ['Mon', 'Wed', 'Mon'],
    });
    assert.deepEqual(changed.days.to, ['Mon', 'Wed']);
  });

  test('a finished reminder that becomes a note is not hidden as finished', async () => {
    const { saved } = await ai('add_reminder', {
      title: 'Passport',
      dueDate: today(),
    });
    await ai('complete_reminder', { id: saved.id });
    await ai('update_note', { id: saved.id, dueDate: null });
    const row = await app.workspaces.find('notes', 'owner-1', saved.id);
    assert.deepEqual([row.dueDate, row.completed], [null, false]);
  });

  test('the same words added to a note twice are kept once', async () => {
    const { saved } = await ai('add_note', { title: 'Log', text: 'Start' });
    const more = { id: saved.id, text: 'Only once' };
    await ai('append_to_note', more);
    assert.ok((await ai('append_to_note', more)).alreadySaved);
    const { text } = await ai('get_note', { id: saved.id });
    assert.equal(text, 'Start\nOnly once');
  });

  test('wrong ids and empty changes are explained', async () => {
    const id = 'f'.repeat(24);
    assert.match(await ai.fails('get_note', { id }), /search_notes/);
    assert.match(await ai.fails('tick_routine', { id }), /list_routines/);
    assert.match(
      await ai.fails('update_workout', { id, title: 'x' }),
      /list_workouts/,
    );
    assert.match(await ai.fails('get_note', { id: 'abc' }), /Use the id/);
    const { saved } = await ai('add_note', { title: 'Nothing to change' });
    assert.match(
      await ai.fails('update_note', { id: saved.id }),
      /at least one/,
    );
    assert.match(
      await ai.fails('add_reminder', { title: 'x', dueDate: '2026-02-30' }),
      /does not exist/,
    );
  });
});

describe('workouts, gym and food', () => {
  let app;
  let ai;
  before(async () => {
    app = await connectFixture();
    ai = await app.ai();
  });
  after(() => app.close());
  const gymRows = async (col) => app.gym.list('owner-1', col);

  test('a simple workout and a gym session both show up in the list', async () => {
    const { saved } = await ai('log_workout', {
      title: 'Evening run',
      type: 'Cardio',
      minutes: 30,
      date: dayBack(1),
    });
    assert.equal(saved.effort, 'Moderate');
    const gym = await ai('log_gym_session', {
      title: 'Push day',
      minutes: 45,
      exercises: [
        {
          name: 'bench press',
          sets: [
            { reps: 10, weightKg: 40, warmup: true },
            { times: 3, reps: 8, weightKg: 60 },
          ],
        },
        { name: 'Plank', sets: [{ seconds: 60 }] },
      ],
    });
    assert.deepEqual(gym.saved.exercises, [
      'Barbell Bench Press - Medium Grip: 4 sets, best 60 kg x 8 reps',
      'Plank: 1 set, best 60 s',
    ]);
    const list = await ai('list_workouts');
    assert.deepEqual(
      list.workouts.map((item) => [item.place, item.title, item.minutes]),
      [
        ['Gym', 'Push day', 45],
        ['Workout tracker', 'Evening run', 30],
      ],
    );
    assert.equal(list.minutes, 75);
    assert.equal((await ai('get_today')).workoutsLast7Days, 2);
  });

  test('a gym session is stored finished, so the app counts it and does not show it as running', async () => {
    const [{ data }] = await gymRows('session');
    assert.equal(
      data.entries[0].exerciseId,
      'Barbell_Bench_Press_-_Medium_Grip',
    );
    assert.ok(data.entries[0].sets.every((set) => set.done));
    assert.equal(
      Date.parse(data.endedAt) - Date.parse(data.startedAt),
      45 * 60000,
    );
    assert.ok(Date.parse(data.endedAt) <= Date.now());
    // The phone and the website get it with their next sync.
    const sync = (await app.site(0, 'post', '/gym/sync', { cursor: 0 })).body;
    assert.ok(sync.changes.some((change) => change.col === 'session'));
  });

  test('a start time is read in the user’s own time zone', async () => {
    const paris = await app.ai(1, 'add', { key: { timeZone: 'Europe/Paris' } });
    await paris('log_gym_session', {
      date: '2026-01-15',
      startTime: '18:30',
      minutes: 60,
      exercises: [{ name: 'Squat', sets: [{ reps: 5, weightKg: 100 }] }],
    });
    const [{ data }] = await app.gym.list('owner-2', 'session');
    assert.equal(data.startedAt, '2026-01-15T17:30:00.000Z');
    assert.equal((await paris('get_today')).timeZone, 'Europe/Paris');
  });

  test('LifeOS counts the minutes itself when the user did not say them', async () => {
    const squats = await ai('log_gym_session', {
      date: dayBack(5),
      exercises: [
        { name: 'Squat', sets: [{ times: 4, reps: 5, weightKg: 80 }] },
      ],
    });
    assert.equal(squats.saved.minutes, 12);
    assert.equal(squats.minutesAreAGuess, true);
  });

  test('unknown exercises are asked about, or added when the user says so', async () => {
    const send = (exercise) => ({
      minutes: 10,
      date: dayBack(3),
      exercises: [{ sets: [{ reps: 5 }], ...exercise }],
    });
    assert.match(
      await ai.fails('log_gym_session', send({ name: 'leg curl' })),
      /Lying Leg Curls/,
    );
    assert.match(
      await ai.fails('log_gym_session', send({ name: 'Zorbing' })),
      /addAsNew/,
    );
    await ai('log_gym_session', send({ name: 'Zorbing', addAsNew: true }));
    assert.deepEqual(
      (await gymRows('exercise')).map((row) => row.data.name),
      ['Zorbing'],
    );
    // Now it is one of the user's own exercises.
    const again = await ai('log_gym_session', {
      ...send({ name: 'zorbing' }),
      date: dayBack(4),
    });
    assert.deepEqual(again.exercises, [{ asked: 'zorbing', used: 'Zorbing' }]);
    assert.equal((await gymRows('exercise')).length, 1);
    assert.match(
      await ai.fails('log_gym_session', send({ name: 'Plank', sets: [{}] })),
      /needs reps, seconds or meters/,
    );
  });

  test('meals: known foods use the app’s numbers, others use the AI’s estimate', async () => {
    const lunch = await ai('log_meal', {
      meal: 'lunch',
      foods: [
        { name: 'roti', quantity: 2 },
        { name: 'Grilled fish', kcal: 220.4, proteinG: 34.26 },
      ],
    });
    assert.deepEqual(
      lunch.saved.map((row) => [
        row.food,
        row.quantity,
        row.kcal,
        row.proteinG,
      ]),
      [
        ['Roti / chapati (plain)', 2, 210, 6.2],
        ['Grilled fish', 1, 220, 34.3],
      ],
    );
    assert.equal(lunch.total.kcal, 430);
    assert.match(lunch.notes[0], /one serving is 1 medium/);
    assert.equal((await ai('get_today')).eatenToday.kcal, 430);
    assert.match(
      await ai.fails('log_meal', {
        meal: 'dinner',
        foods: [{ name: 'roti' }, { name: 'Sushi platter' }],
      }),
      /no numbers for "Sushi platter".*Nothing was saved/s,
    );
    const day = await ai('get_food_and_weight');
    assert.equal(day.days[0].meals.length, 2);
  });

  test('names in other scripts and short names never match the wrong thing', async () => {
    for (const name of ['दाल मखनी', 'water', '!!!'])
      assert.match(
        await ai.fails('log_meal', { meal: 'dinner', foods: [{ name }] }),
        /Nothing was saved/,
        name,
      );
    assert.match(
      await ai.fails('log_gym_session', {
        exercises: [{ name: 'दंड बैठक', sets: [{ reps: 10 }] }],
      }),
      /दंड बैठक/,
    );
    const { saved } = await ai('log_meal', {
      meal: 'dinner',
      foods: [{ name: 'दाल मखनी', kcal: 300 }],
    });
    assert.deepEqual([saved[0].food, saved[0].kcal], ['दाल मखनी', 300]);
    await ai('undo_add', { id: saved[0].id });
  });

  test('more than 31 days of food says that there is more', async () => {
    for (let day = 40; day < 73; day++)
      await app.gym.apply(
        'owner-2',
        [
          {
            col: 'meal',
            id: `meal-${day}`,
            updatedAt: day,
            deleted: false,
            data: {
              date: dayBack(day),
              slot: 'lunch',
              name: 'Rice',
              kcal: 200,
              qty: 1,
            },
          },
        ],
        {},
      );
    const other = await app.ai(1);
    const ask = (from) =>
      other('get_food_and_weight', { from: dayBack(from), to: dayBack(40) });
    const cut = await ask(80);
    assert.equal(cut.days.length, 31);
    assert.match(cut.more, /newest 31 days/);
    assert.equal((await ask(60)).more, undefined);
  });

  test('body weight is saved and read back', async () => {
    await ai('log_body_weight', { weightKg: 72.36, date: dayBack(7) });
    await ai('log_body_weight', { weightKg: 71.9, waistCm: 84 });
    const read = await ai('get_food_and_weight', { from: dayBack(10) });
    assert.deepEqual(
      read.weights.map((row) => row.weightKg),
      [71.9, 72.4],
    );
    assert.equal(read.latestWeight.waistCm, 84);
    assert.match(await ai.fails('log_body_weight', { weightKg: 5 }), /25/);
  });
});

for (const linked of [false, true])
  describe(`money and khata (${linked ? 'phone linked' : 'website only'})`, () => {
    let app;
    let ai;
    before(async () => {
      app = await connectFixture({ linked });
      ai = await app.ai();
    });
    after(() => app.close());

    test('a payment is saved in paise and shows up on the website', async () => {
      const { saved } = await ai('add_transaction', {
        title: 'Lunch with Rahul',
        amount: 249.99,
        category: 'food',
        time: '13:05',
        paidWith: 'UPI',
      });
      assert.deepEqual(
        [saved.amount, saved.category, saved.type, saved.date, saved.paidWith],
        [249.99, 'Food', 'expense', today(), 'UPI'],
      );
      const { items } = (await app.site(0, 'get', '/money/txns').expect(200))
        .body;
      assert.deepEqual(
        items.map((row) => [row.id, row.amountMinor, row.direction]),
        [[saved.id, 24999, 'debit']],
      );
    });

    test('totals, categories, income and budgets add up', async () => {
      await ai('add_transaction', {
        title: 'Petrol',
        amount: 1000,
        category: 'Fuel',
      });
      await ai('add_transaction', {
        title: 'December salary',
        amount: 50000,
        type: 'income',
        category: 'Salary',
      });
      const first = await ai('set_budget', { amount: 5000 });
      assert.equal(first.before, null);
      const second = await ai('set_budget', { amount: 6000 });
      assert.deepEqual(
        [second.before, second.saved.limit, second.saved.left],
        [5000, 6000, 4750.01],
      );
      await ai('set_budget', { amount: 1500, category: 'fuel' });
      const sum = await ai('spending_summary');
      assert.deepEqual(
        [sum.spent, sum.income, sum.payments],
        [1249.99, 50000, 2],
      );
      assert.deepEqual(sum.byCategory, [
        { category: 'Fuel', spent: 1000 },
        { category: 'Food', spent: 249.99 },
      ]);
      assert.equal(sum.budgetsForWholeMonth.length, 2);
      assert.equal(sum.biggest[0].title, 'Petrol');
      const fuel = await ai('spending_summary', { category: 'fuel' });
      assert.deepEqual([fuel.spent, fuel.payments], [1000, 1]);
      const day = await ai('get_today');
      assert.deepEqual(
        [day.money.month, day.money.spent, day.money.budget],
        [monthOf(today()), 1249.99, { limit: 6000, left: 4750.01 }],
      );
    });

    test('lists filter by words, type and dates', async () => {
      const titles = async (args) =>
        (await ai('list_transactions', args)).payments.map((row) => row.title);
      assert.deepEqual(await titles({ query: 'rahul' }), ['Lunch with Rahul']);
      assert.deepEqual(await titles({ type: 'income' }), ['December salary']);
      assert.deepEqual(await titles({ to: dayBack(1) }), []);
      const short = await ai('list_transactions', { limit: 1 });
      assert.deepEqual([short.payments.length, short.more], [1, true]);
      assert.match(
        await ai.fails('list_transactions', { from: today(), to: dayBack(3) }),
        /must not be after/,
      );
    });

    test('a payment can be changed, and the answer says what changed', async () => {
      const [{ id }] = (await ai('list_transactions', { query: 'petrol' }))
        .payments;
      const { changed } = await ai('update_transaction', {
        id,
        amount: 1200.5,
        category: 'Travel',
      });
      assert.deepEqual(changed, {
        amount: { from: 1000, to: 1200.5 },
        category: { from: 'Fuel', to: 'Travel' },
      });
      assert.match(
        await ai.fails('update_transaction', { id, category: 'Rockets' }),
        /no category "Rockets".*Food, Groceries/s,
      );
      assert.match(
        await ai.fails('update_transaction', {
          id: 'e'.repeat(24),
          amount: 1,
        }),
        /not found/i,
      );
    });

    test('a payment the phone may already have is pointed out', async () => {
      const again = await ai('add_transaction', {
        title: 'Food court',
        amount: 249.99,
      });
      assert.deepEqual(names(again.sameAmountNearby), ['Lunch with Rahul']);
      assert.match(again.hint, /undo_add/);
      await ai('undo_add', { id: again.saved.id });
      assert.deepEqual(
        (await ai('list_transactions', { query: 'court' })).payments,
        [],
      );
    });

    test('khata: who owes whom, close names are asked about, nothing counts as spending', async () => {
      const before = (await ai('spending_summary')).spent;
      const gave = await ai('add_khata_entry', {
        person: 'rahul sharma',
        direction: 'i_gave',
        amount: 500,
        note: 'Cab',
      });
      assert.deepEqual(
        [gave.saved.person, gave.saved.newPerson, gave.now],
        ['Rahul Sharma', true, 'They owe the user ₹500'],
      );
      const got = await ai('add_khata_entry', {
        person: 'Rahul Sharma',
        direction: 'i_got',
        amount: 700,
      });
      assert.deepEqual(
        [got.saved.newPerson, got.now],
        [undefined, 'The user owes them ₹200'],
      );
      assert.match(
        await ai.fails('add_khata_entry', {
          person: 'Rahul',
          direction: 'i_gave',
          amount: 10,
        }),
        /Did the user mean Rahul Sharma\?/,
      );
      await ai('add_khata_entry', {
        person: 'Rahul',
        direction: 'i_gave',
        amount: 10,
        newPerson: true,
      });
      const all = await ai('list_khata');
      assert.deepEqual([all.owedToUser, all.userOwes], [10, 200]);
      const one = await ai('list_khata', { person: 'rahul sharma' });
      assert.deepEqual(
        one.entries.map((row) => [row.direction, row.amount]),
        [
          ['i_got', 700],
          ['i_gave', 500],
        ],
      );
      assert.equal((await ai('spending_summary')).spent, before);
    });

    test('taking back a khata entry also removes a person added only for it', async () => {
      const { saved } = await ai('add_khata_entry', {
        person: 'Typo Name',
        direction: 'i_gave',
        amount: 99,
      });
      await ai('undo_add', { id: saved.id });
      const people = (await ai('list_khata')).people.map((row) => row.person);
      assert.ok(!people.includes('Typo Name'));
      assert.ok(people.includes('Rahul Sharma'));
    });

    test('taking back a khata entry keeps a person who was there before, or was used since', async () => {
      const contacts = () => app.money.list('contacts', 'owner-1');
      const add = (person) =>
        ai('add_khata_entry', { person, direction: 'i_gave', amount: 40 });
      const named = async (name) =>
        (await contacts()).find((row) => row.name === name);
      // Hidden in the archive: the same person comes back, and stays after taking back.
      const first = await add('Meena Rao');
      await ai('undo_add', { id: first.saved.id });
      const made = await app
        .site(0, 'post', '/money/khata/contacts', { name: 'Meena Rao' })
        .expect(201);
      const { id } = made.body.contact ?? made.body;
      await app
        .site(0, 'patch', `/money/khata/contacts/${id}`, { archived: true })
        .expect(200);
      const again = await add('Meena Rao');
      assert.equal(again.saved.newPerson, undefined);
      assert.equal(again.saved.backFromArchive, true);
      await ai('undo_add', { id: again.saved.id });
      assert.equal((await named('Meena Rao')).id, id);
      // New with the entry, but the user wrote a note on it since.
      const fresh = await add('Kabir Das');
      const kabir = await named('Kabir Das');
      await app
        .site(0, 'patch', `/money/khata/contacts/${kabir.id}`, {
          note: 'Neighbour',
        })
        .expect(200);
      await ai('undo_add', { id: fresh.saved.id });
      assert.equal((await named('Kabir Das')).note, 'Neighbour');
    });

    if (linked) {
      test('a payment split on the phone counts part by part and is not changed here', async () => {
        const id = '1'.repeat(24);
        const row = (col, uid, data) => ({
          col,
          id: uid,
          updatedAt: 5,
          deleted: false,
          data: { uid, ...data },
        });
        const part = (uid, name, amountPaise) =>
          row('split', uid, {
            transactionId: id,
            categoryId: systemUid(name),
            amountPaise,
          });
        await app.moneyRecords.apply(
          'owner-1',
          [
            row('txn', id, {
              amountPaise: 100000,
              direction: 'debit',
              channel: 'upi',
              status: 'cleared',
              source: 'sms',
              occurredAt: Date.now() - 1000,
              merchantRaw: 'Big Mart',
              categoryId: systemUid('Shopping'),
            }),
            part('2'.repeat(24), 'Shopping', 70000),
            part('3'.repeat(24), 'Health', 30000),
          ],
          { fromPhone: true },
        );
        const summary = await ai('spending_summary', {
          category: 'Health',
          from: dayBack(1),
        });
        const mart = summary.biggest.find((txn) => txn.id === id);
        assert.equal(mart.amount, 300);
        const { payments } = await ai('list_transactions', {
          category: 'Health',
        });
        const listed = payments.find((txn) => txn.id === id);
        assert.deepEqual(listed.parts, [
          { category: 'Shopping', amount: 700 },
          { category: 'Health', amount: 300 },
        ]);
        for (const change of [{ amount: 5 }, { category: 'Health' }])
          assert.match(
            await ai.fails('update_transaction', { id, ...change }),
            /split over several categories/,
          );
        await ai('update_transaction', { id, note: 'Monthly shop' });
      });

      test('a budget from the phone counts for every month', async () => {
        const budget = { category: 'Health', amount: 2000 };
        assert.equal((await ai('set_budget', budget)).month, 'every month');
        assert.match(
          await ai.fails('set_budget', { ...budget, month: '2027-05' }),
          /count for every month/,
        );
      });
    }
  });

describe('safety', () => {
  let app;
  before(async () => (app = await connectFixture()));
  after(() => app.close());

  test('the same save sent twice, even at the same moment, is kept once', async () => {
    const ai = await app.ai();
    const lunch = { title: 'Tea', amount: 20 };
    const answers = await Promise.all([
      ai('add_transaction', lunch),
      ai('add_transaction', lunch),
      ai('add_transaction', { ...lunch, title: 'Coffee' }),
    ]);
    assert.equal(answers.filter((row) => row.saved).length, 2);
    const [repeat] = answers.filter((row) => row.alreadySaved);
    assert.match(repeat.hint, /allowDuplicate/);
    const second = await ai('add_transaction', {
      ...lunch,
      allowDuplicate: true,
    });
    assert.ok(second.saved.id);
    assert.equal((await ai('list_transactions')).payments.length, 3);
    // Taken back on purpose, then added again: that is a new entry, not a repeat.
    const note = await ai('add_note', { title: 'Idea' });
    await ai('undo_add', { id: note.saved.id });
    assert.ok((await ai('add_note', { title: 'Idea' })).saved.id);
  });

  test('undo takes back only what an AI app added, once', async () => {
    const ai = await app.ai();
    const mine = (
      await app
        .site(0, 'post', '/workspaces/notes', { title: 'Typed by hand' })
        .expect(201)
    ).body.entry;
    assert.match(
      await ai.fails('undo_add', { id: mine.id }),
      /Only entries added by an AI app/,
    );
    const added = [
      (await ai('add_note', { title: 'A' })).saved.id,
      (await ai('add_reminder', { title: 'B', dueDate: today() })).saved.id,
      (await ai('add_routine', { title: 'C' })).saved.id,
      (await ai('log_workout', { title: 'D', type: 'Other', minutes: 5 })).saved
        .id,
      (
        await ai('log_gym_session', {
          minutes: 5,
          exercises: [{ name: 'Plank', sets: [{ seconds: 30 }] }],
        })
      ).saved.id,
      (await ai('log_body_weight', { weightKg: 70 })).saved.id,
      ...(
        await ai('log_meal', {
          meal: 'snack',
          foods: [{ name: 'Banana' }, { name: 'Apple' }],
        })
      ).saved.map((row) => row.id),
    ];
    for (const id of added.slice(0, -1)) await ai('undo_add', { id });
    // One food of a meal can go while the other stays.
    const { days } = await ai('get_food_and_weight');
    assert.deepEqual(
      days[0].meals.map((row) => row.food),
      ['Apple'],
    );
    assert.deepEqual((await ai('list_workouts')).workouts, []);
    assert.deepEqual((await ai('list_routines')).routines, []);
    assert.match(await ai.fails('undo_add', { id: added[0] }), /Only entries/);
    assert.ok(await app.workspaces.find('notes', 'owner-1', mine.id));
    // Deleted by hand first: nothing breaks.
    const gone = (await ai('add_note', { title: 'Gone' })).saved.id;
    await app.site(0, 'delete', `/workspaces/notes/${gone}`).expect(204);
    assert.match(await ai.fails('undo_add', { id: gone }), /already gone/);
  });

  test('undo never removes what the user wrote afterwards', async () => {
    const ai = await app.ai();
    const { saved } = await ai('add_note', { title: 'Trip', text: 'Plan' });
    // Changed by an AI app only: it can still be taken back.
    await ai('append_to_note', { id: saved.id, text: 'Tickets' });
    await app
      .site(0, 'patch', `/workspaces/notes/${saved.id}`, {
        title: 'Trip',
        body: 'My own long text',
      })
      .expect(200);
    assert.match(
      await ai.fails('undo_add', { id: saved.id }),
      /changed after it was added/,
    );
    // An AI change on top of it does not hide that.
    await ai('append_to_note', { id: saved.id, text: 'Hotel' });
    assert.match(
      await ai.fails('undo_add', { id: saved.id }),
      /changed after it was added/,
    );
    const other = (await ai('add_note', { title: 'Trip 2' })).saved.id;
    await ai('update_note', { id: other, title: 'Trip two' });
    await ai('undo_add', { id: other });
    assert.equal(await app.workspaces.find('notes', 'owner-1', other), null);
  });

  test('taking back one food names that food and keeps the repeat guard', async (context) => {
    const own = await connectFixture();
    context.after(() => own.close());
    const ai = await own.ai();
    const meal = {
      meal: 'dinner',
      foods: [{ name: 'Banana' }, { name: 'Apple' }],
    };
    const { saved } = await ai('log_meal', meal);
    const answer = await ai('undo_add', { id: saved[0].id });
    assert.match(answer.takenBack, new RegExp(`^${saved[0].food}, from: `));
    assert.ok((await ai('log_meal', meal)).alreadySaved);
    await ai('undo_add', { id: saved[1].id });
    assert.ok((await ai('log_meal', meal)).saved);
  });

  test('the same words on another day are a new entry', async () => {
    const ai = await app.ai();
    const row = { title: 'Tea stall', amount: 15 };
    await ai('add_transaction', { ...row, date: dayBack(1) });
    assert.ok((await ai('add_transaction', row)).saved);
    assert.ok(
      (await ai('add_transaction', { ...row, date: today() })).alreadySaved,
    );
  });

  test('a save that waited behind account deletion is not written', async () => {
    const own = await connectFixture();
    try {
      const ai = await own.ai();
      own.owners[0].demoExpiresAt = new Date(Date.now() + 3600000);
      let finish;
      own.slow.deletion = new Promise((resolve) => (finish = resolve));
      const started = new Promise(
        (resolve) => (own.slow.deletionStarted = resolve),
      );
      const deleting = own
        .site(0, 'delete', '/auth/account', { confirmation: 'DELETE' })
        .then((response) => response.status);
      await started;
      // The key is checked once when the call arrives. From there on it can only wait.
      const findKey = own.connect.findKey;
      const arrived = new Promise((resolve) => {
        own.connect.findKey = async (...args) => {
          const row = await findKey(...args);
          resolve();
          return row;
        };
      });
      const save = ai.fails('add_note', { title: 'Too late' });
      await arrived;
      await new Promise((resolve) => setTimeout(resolve, 100));
      finish();
      assert.equal(await deleting, 204);
      assert.match(await save, /switched off/);
      assert.deepEqual(own.workspaces._rows, []);
    } finally {
      await own.close();
    }
  });

  test('entries older than a day cannot be taken back', async () => {
    const ai = await app.ai();
    const { saved } = await ai('add_note', { title: 'Old' });
    app.connect._changes.at(-1).createdAt = new Date(Date.now() - 25 * 3600000);
    assert.match(await ai.fails('undo_add', { id: saved.id }), /last 24 hours/);
  });

  test('one person’s AI never reads, changes or takes back another’s data', async () => {
    const mine = await app.ai(0);
    const other = await app.ai(1);
    const note = (await mine('add_note', { title: 'Secret plan' })).saved;
    const routine = (await mine('add_routine', { title: 'Secret habit' }))
      .saved;
    const paid = (
      await mine('add_transaction', { title: 'Secret gift', amount: 77 })
    ).saved;
    await mine('add_khata_entry', {
      person: 'Secret Friend',
      direction: 'i_gave',
      amount: 5,
    });
    for (const [tool, args] of [
      ['get_note', { id: note.id }],
      ['append_to_note', { id: note.id, text: 'x' }],
      ['update_note', { id: note.id, title: 'x' }],
      ['tick_routine', { id: routine.id }],
      ['update_routine', { id: routine.id, title: 'x' }],
      ['update_transaction', { id: paid.id, amount: 1 }],
      ['undo_add', { id: note.id }],
      ['undo_add', { id: paid.id }],
      ['list_khata', { person: 'Secret Friend' }],
    ])
      assert.ok(await other.fails(tool, args), tool);
    for (const [tool, args] of [
      ['get_today', {}],
      ['search_notes', { status: 'all' }],
      ['list_routines', {}],
      ['list_transactions', {}],
      ['spending_summary', {}],
      ['list_khata', {}],
      ['list_workouts', {}],
      ['get_food_and_weight', {}],
    ])
      assert.doesNotMatch(
        JSON.stringify(await other(tool, args)),
        /secret|77/i,
        tool,
      );
    assert.equal(
      (await mine('get_note', { id: note.id })).title,
      'Secret plan',
    );
    const seen = (await app.site(1, 'get', '/connect').expect(200)).body;
    assert.deepEqual(seen.changes, []);
  });

  test('every save is listed for its owner in plain words', async () => {
    const ai = await app.ai(1, 'edit', { key: { name: 'Claude on phone' } });
    const { saved } = await ai('add_transaction', {
      title: 'Movie',
      amount: 300,
      category: 'Entertainment',
    });
    await ai('update_transaction', { id: saved.id, amount: 350 });
    await ai('undo_add', { id: saved.id });
    await ai('get_today');
    const { changes } = (await app.site(1, 'get', '/connect').expect(200)).body;
    assert.deepEqual(
      changes.map((row) => [row.app, row.summary, row.takenBack]),
      [
        [
          'Claude on phone',
          `Took back: Added expense: Movie, ₹300 (Entertainment, ${today()})`,
          false,
        ],
        ['Claude on phone', 'Changed payment: Movie, ₹350', false],
        [
          'Claude on phone',
          `Added expense: Movie, ₹300 (Entertainment, ${today()})`,
          true,
        ],
      ],
    );
  });

  test('an unexpected failure keeps its details private and does not break the next call', async (context) => {
    const logged = [];
    context.mock.method(console, 'error', (...words) => logged.push(words));
    const ai = await app.ai();
    const create = app.workspaces.create;
    app.workspaces.create = async () => {
      throw new TypeError('mongodb://user:password@host exploded');
    };
    const words = await ai.fails('add_note', { title: 'Boom' });
    app.workspaces.create = create;
    assert.match(words, /Something went wrong/);
    assert.doesNotMatch(JSON.stringify([words, logged]), /password/);
    assert.ok((await ai('add_note', { title: 'Boom' })).saved.id);
  });

  test('a save still counts when only its line in the list fails', async (context) => {
    context.mock.method(console, 'error', () => {});
    const ai = await app.ai();
    const addChange = app.connect.addChange;
    app.connect.addChange = async () => {
      throw new Error('list is full');
    };
    const { saved } = await ai('add_note', { title: 'Kept' });
    app.connect.addChange = addChange;
    assert.equal((await ai('get_note', { id: saved.id })).title, 'Kept');
  });

  test('without Money or Gym the rest still works', async () => {
    const small = await connectFixture({ without: ['money', 'gym'] });
    try {
      const ai = await small.ai();
      const day = await ai('get_today');
      assert.equal(day.money, undefined);
      assert.match(
        await ai.fails('add_transaction', { title: 'x', amount: 1 }),
        /Money is not available/,
      );
      assert.match(
        await ai.fails('log_body_weight', { weightKg: 70 }),
        /Gym is not available/,
      );
      assert.deepEqual((await ai('list_workouts')).workouts, []);
    } finally {
      await small.close();
    }
  });
});
