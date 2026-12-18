import { Check, Flame, Pin, Timer } from 'lucide-react';

/* Small, still pieces of the real LifeOS screens, one per chapter. */

function TodayCard() {
  return (
    <div className="sc sc-today">
      <div className="sc-head">
        <span className="sc-label">Today</span>
        <span className="sc-chip">4 left</span>
      </div>
      <div className="sc-stats">
        <span data-space="routines">
          <b>3/4</b>
          <small>Routines</small>
        </span>
        <span data-space="workouts">
          <b>Push</b>
          <small>Gym day</small>
        </span>
        <span data-space="money">
          <b>₹1,240</b>
          <small>Spent today</small>
        </span>
      </div>
      <ul className="sc-list">
        <li data-space="notes">
          <i /> Call the bank about the card <em>11:00</em>
        </li>
        <li data-space="routines">
          <i /> Evening stretch <em>19:30</em>
        </li>
        <li data-space="money">
          <i /> Electricity bill due <em>Fri</em>
        </li>
      </ul>
    </div>
  );
}

function NotesCard() {
  return (
    <div className="sc sc-notes">
      <div className="sc-note is-pinned">
        <span className="sc-note-top">
          <Pin size={13} /> Pinned · Home
        </span>
        <b>Groceries</b>
        <p>Milk, eggs, coriander, atta 5 kg, dishwash bar</p>
      </div>
      <div className="sc-note">
        <span className="sc-note-top">Idea</span>
        <b>Weekend trip</b>
        <p>Ask Priya about dates. Book the train early.</p>
      </div>
      <div className="sc-note sc-note-due">
        <span className="sc-note-top">Reminder · Tomorrow 9:00</span>
        <b>Renew bike insurance</b>
      </div>
    </div>
  );
}

function WorkoutsCard() {
  const bars = [30, 0, 62, 48, 0, 80, 40];
  return (
    <div className="sc sc-workouts">
      <div className="sc-head">
        <span className="sc-label">Push day</span>
        <span className="sc-chip">
          <Timer size={13} /> 52 min
        </span>
      </div>
      <pre className="sc-sets">
        {
          'Bench press   4 × 8   60 kg\nOverhead      3 × 10  30 kg\nDips          3 × 12'
        }
      </pre>
      <div className="sc-felt">
        <span>Energy</span>
        <span className="sc-dots">
          {[1, 1, 1, 1, 0].map((on, index) => (
            <i key={index} className={on ? 'on' : ''} />
          ))}
        </span>
      </div>
      <div className="sc-week">
        {bars.map((height, index) => (
          <i key={index} style={{ '--h': `${Math.max(height, 5)}%` }} />
        ))}
      </div>
    </div>
  );
}

function RoutinesCard() {
  const rows = [
    {
      title: 'Drink 8 glasses of water',
      streak: 12,
      days: [1, 1, 1, 1, 1, 1, 1],
    },
    { title: 'Read 10 pages', streak: 4, days: [0, 1, 0, 1, 1, 1, 1] },
    { title: 'Night skin care', streak: 2, days: [1, 0, 1, 0, 0, 1, 1] },
  ];
  return (
    <div className="sc sc-routines">
      {rows.map((row) => (
        <div className="sc-routine" key={row.title}>
          <span className="sc-check">
            <Check size={12} strokeWidth={3} />
          </span>
          <div>
            <b>{row.title}</b>
            <small>
              <Flame size={12} /> {row.streak} day streak
            </small>
          </div>
          <span className="sc-seven">
            {row.days.map((on, index) => (
              <i key={index} className={on ? 'on' : ''} />
            ))}
          </span>
        </div>
      ))}
    </div>
  );
}

function MoneyCard() {
  const slices = [
    { cat: 'Shopping', share: 34 },
    { cat: 'Food', share: 25 },
    { cat: 'Bills', share: 16 },
    { cat: 'Travel', share: 12 },
    { cat: 'Health', share: 13 },
  ];
  let start = 0;
  return (
    <div className="sc sc-money">
      <div className="sc-donut-wrap">
        <svg viewBox="0 0 42 42" className="sc-donut">
          {slices.map(({ cat, share }) => {
            const offset = 25 - start;
            start += share;
            return (
              <circle
                key={cat}
                data-cat={cat}
                cx="21"
                cy="21"
                r="15.9"
                pathLength="100"
                strokeDasharray={`${share - 1.2} ${100 - share + 1.2}`}
                strokeDashoffset={offset}
              />
            );
          })}
        </svg>
        <span className="sc-donut-mid">
          <small>This month</small>
          <b>₹46,848</b>
        </span>
      </div>
      <div className="sc-khata">
        <span className="sc-label">Khata</span>
        <p>
          <span>Rahul owes you</span>
          <b className="in">₹2,500</b>
        </p>
        <p>
          <span>You owe Priya</span>
          <b className="out">₹1,500</b>
        </p>
      </div>
    </div>
  );
}

const CHAPTERS = [
  {
    id: 'today',
    label: 'Today',
    title: 'See the whole day at a glance.',
    body: 'Routines, the gym, reminders and spending meet on one screen, so the morning starts with a plan.',
    Card: TodayCard,
  },
  {
    id: 'notes',
    label: 'Notes',
    title: 'Catch a thought before it goes.',
    body: 'Notes, checklists and reminders with a date. Pin what matters and find anything with search.',
    Card: NotesCard,
  },
  {
    id: 'workouts',
    label: 'Gym',
    title: 'Log every set in seconds.',
    body: 'Pick the day, add sets, reps and weight. Your week of training fills in as you go.',
    Card: WorkoutsCard,
  },
  {
    id: 'routines',
    label: 'Routines',
    title: 'Keep small promises.',
    body: 'Tick a routine once a day and watch the streak grow. The last seven days sit right beside it.',
    Card: RoutinesCard,
  },
  {
    id: 'money',
    label: 'Money & khata',
    title: 'Know where the money goes.',
    body: 'Spending by category, budgets and a khata for who owes whom. All in rupees.',
    Card: MoneyCard,
  },
];

/**
 * Five chapters, one per space, shown inside one app window. On a wide screen with
 * motion on, the landing motion hook pins this section and scrubs from chapter to
 * chapter as you scroll (it adds `is-pinned`). Otherwise the chapters simply stack.
 */
export default function SpacesStory() {
  return (
    <section className="spaces" id="spaces" aria-labelledby="spaces-title">
      <div className="spaces-stage">
        <header className="spaces-intro">
          <span className="l-eyebrow">
            <i /> Inside LifeOS
          </span>
          <h2 id="spaces-title">Five spaces. One app.</h2>
        </header>
        <ol className="spaces-rail" aria-hidden="true">
          {CHAPTERS.map((chapter, index) => (
            <li key={chapter.id} data-space={chapter.id}>
              <span>{String(index + 1).padStart(2, '0')}</span>
              {chapter.label}
            </li>
          ))}
        </ol>
        <div className="spaces-window" aria-hidden="true">
          <span className="spaces-window-bar">
            <i />
            <i />
            <i />
          </span>
        </div>
        <div className="chapters">
          {CHAPTERS.map(({ id, label, title, body, Card }, index) => (
            <article className="chapter" data-space={id} key={id}>
              <div className="chapter-copy">
                <span className="chapter-num">
                  {String(index + 1).padStart(2, '0')}
                  <em>{label}</em>
                </span>
                <h3>{title}</h3>
                <p>{body}</p>
              </div>
              <div className="chapter-card" aria-hidden="true">
                <Card />
              </div>
            </article>
          ))}
        </div>
      </div>
    </section>
  );
}
