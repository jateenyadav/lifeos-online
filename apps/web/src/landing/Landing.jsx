import { memo, useRef, useState } from 'react';
import {
  ArrowDownRight,
  ArrowRight,
  Dumbbell,
  Heart,
  NotebookPen,
  Pause,
  Play,
  Plane,
  Receipt,
  Repeat,
  Sparkles,
  Sun,
  Users,
  Wallet,
} from 'lucide-react';
import { LookMenu } from '../ui/LookPicker.jsx';
import ThemeToggle from '../ui/ThemeToggle.jsx';
import { useLook } from '../ui/prefs.js';
import { lookWord } from '../ui/looks.js';
import HeroScene from './HeroScene.jsx';
import AppFrame from './AppFrame.jsx';
import SpacesStory from './SpacesStory.jsx';
import Preloader, { shouldPreload } from './Preloader.jsx';
import Cursor from './Cursor.jsx';
import { useLandingMotion } from './useLandingMotion.js';
import './landing.css';
import './landing-looks.css';

function Brand() {
  return (
    <a className="l-brand" href="/" aria-label="LifeOS home">
      <span className="l-brand-mark" aria-hidden="true">
        <i />
        <i />
        <i />
      </span>
      <span>
        life<b>OS</b>
      </span>
    </a>
  );
}

const DAY = [
  {
    time: '07:10',
    part: 'Morning',
    space: 'routines',
    icon: Heart,
    title: 'Water, a walk, done.',
    body: 'Tick two routines before breakfast. Today shows what is left and how your streaks are going.',
    lines: ['Drink 8 glasses of water', '20 minute walk', 'Read 10 pages'],
  },
  {
    time: '13:40',
    part: 'Afternoon',
    space: 'money',
    icon: Wallet,
    title: 'Lunch was ₹240.',
    body: 'Add it in a few taps. The month total, the budget bar and the food category all update at once.',
    lines: ['Food · ₹240', 'Cab · ₹180', 'Budget used · 64%'],
  },
  {
    time: '18:30',
    part: 'Evening',
    space: 'workouts',
    icon: Dumbbell,
    title: 'Forty-five minutes, felt strong.',
    body: 'Log the session set by set in the Gym. Your week of training fills in and the streak holds.',
    lines: [
      'Squat · 3 × 10 · 60 kg',
      'Bench · 3 × 8 · 40 kg',
      'Streak · 3 weeks',
    ],
  },
  {
    time: '22:15',
    part: 'Night',
    space: 'notes',
    icon: NotebookPen,
    title: 'Write it down, then switch off.',
    body: 'Jot tomorrow’s reminder and close the app. It will be waiting at nine.',
    lines: ['Renew bike insurance', 'Reminder · 9:00', 'Pinned · Home'],
  },
];

const MONEY = [
  {
    icon: Wallet,
    title: 'Budgets',
    body: 'Set a monthly limit and see how much is left, by category.',
    visual: 'budget',
  },
  {
    icon: Users,
    title: 'Khata',
    body: 'Who owes whom, person by person. Settle up with one tap.',
    visual: 'khata',
  },
  {
    icon: Plane,
    title: 'Trips',
    body: 'Keep a trip’s spending together, then see the total when you are home.',
    visual: 'trip',
  },
  {
    icon: Repeat,
    title: 'Subscriptions',
    body: 'Every repeat payment in one list, with the next date it is due.',
    visual: 'subs',
  },
  {
    icon: Receipt,
    title: 'Reimbursements',
    body: 'Track what work owes you back until it lands in your account.',
    visual: 'reimburse',
  },
  {
    icon: Sun,
    title: 'Insights',
    body: 'Plain notes on your month: where it went up, and where it went down.',
    visual: 'insight',
  },
];

function MoneyVisual({ kind }) {
  if (kind === 'budget')
    return (
      <div className="mv mv-budget">
        {[
          ['Food', 72],
          ['Shopping', 48],
          ['Travel', 30],
        ].map(([cat, value]) => (
          <span key={cat} data-cat={cat}>
            <em>{cat}</em>
            <i style={{ '--w': `${value}%` }} />
          </span>
        ))}
      </div>
    );
  if (kind === 'khata')
    return (
      <div className="mv mv-khata">
        <p>
          <span>Rahul</span>
          <b className="in">+ ₹2,500</b>
        </p>
        <p>
          <span>Priya</span>
          <b className="out">− ₹1,500</b>
        </p>
        <p>
          <span>Meera</span>
          <b className="in">+ ₹300</b>
        </p>
      </div>
    );
  if (kind === 'trip')
    return (
      <div className="mv mv-trip">
        <b>Goa, 4 days</b>
        <span className="mv-trip-bar">
          <i data-cat="Travel" style={{ width: '44%' }} />
          <i data-cat="Food" style={{ width: '31%' }} />
          <i data-cat="Shopping" style={{ width: '25%' }} />
        </span>
        <em>₹18,450 in total</em>
      </div>
    );
  if (kind === 'subs')
    return (
      <div className="mv mv-subs">
        {[
          ['Music', '₹119', '2 Jan'],
          ['Cloud storage', '₹130', '9 Jan'],
          ['Gym', '₹1,500', '15 Jan'],
        ].map(([name, cost, date]) => (
          <p key={name}>
            <span>{name}</span>
            <em>{date}</em>
            <b>{cost}</b>
          </p>
        ))}
      </div>
    );
  if (kind === 'reimburse')
    return (
      <div className="mv mv-reimburse">
        <span className="mv-step is-done">Submitted</span>
        <span className="mv-step is-done">Approved</span>
        <span className="mv-step">Paid back</span>
        <b>₹3,260 waiting</b>
      </div>
    );
  return (
    <div className="mv mv-insight">
      <p>
        Food is <b className="out">18% higher</b> than last month.
      </p>
      <p>
        Travel is <b className="in">₹1,200 lower</b>.
      </p>
    </div>
  );
}

/** The hero and closing words per look. Beast Mode and Level Up keep their own voice. */
const HERO = {
  classic: {
    eyebrow: 'Notes · Gym · Habits · Money · Khata',
    title: (
      <>
        Your whole day, <br />
        <em>in one app.</em>
      </>
    ),
    sub: 'Plan the day, log the workout, keep the streak and see where the money went. One account for the web and Android.',
    close: 'Start with one small thing.',
  },
  beast: {
    eyebrow: 'Gym · Food · Steps · Money · Notes',
    title: (
      <>
        No zero <br />
        <em>days.</em>
      </>
    ),
    sub: 'Your gym, your food, your steps. One app. Now go. One account for the web and Android.',
    close: 'You said you would.',
  },
  arcade: {
    eyebrow: 'Daily quests · XP · Levels',
    title: (
      <>
        Player 1 <br />
        <em>ready?</em>
      </>
    ),
    sub: 'Daily quests: lift, eat, walk. Earn XP. Level up your life. One save file for the web and Android.',
    close: 'Press start.',
  },
};

const MARQUEE = [
  'Notes',
  'Gym',
  'Routines',
  'Money',
  'Khata',
  'Trips',
  'Reminders',
  'Budgets',
];

function Marquee({ look }) {
  const [paused, setPaused] = useState(false);
  // Beast Mode runs its own chant through the band.
  const chant = lookWord(look, 'marquee', '')
    .split('·')
    .map((word) => word.trim())
    .filter(Boolean);
  const words = chant.length ? [...chant, ...MARQUEE.slice(0, 4)] : MARQUEE;
  const row = (words, key) => (
    <div className="marquee-row" key={key} aria-hidden="true">
      {[0, 1].map((copy) => (
        <span className="marquee-set" key={copy}>
          {words.map((word) => (
            <span key={word}>
              {word}
              <Sparkles size={28} />
            </span>
          ))}
        </span>
      ))}
    </div>
  );
  return (
    <section
      className="marquee"
      aria-label="Everything in LifeOS"
      data-paused={paused ? 'yes' : 'no'}
    >
      <p className="sr-only">{words.join(', ')}</p>
      {row(words, 'a')}
      {row([...words].reverse(), 'b')}
      <button
        type="button"
        className="marquee-pause"
        onClick={() => setPaused(!paused)}
        aria-pressed={paused}
        aria-label={paused ? 'Play the moving words' : 'Pause the moving words'}
      >
        {paused ? <Play size={13} /> : <Pause size={13} />}
      </button>
    </section>
  );
}

/**
 * Everything between the hero and the sign-in section. Memoised: typing in the
 * sign-in form re-renders Landing, and this long part never needs to follow.
 */
const Story = memo(function Story({ moving, look }) {
  return (
    <>
      <section className="manifesto" id="manifesto" aria-label="Why LifeOS">
        <p className="manifesto-text">
          Most apps hold one slice of your day. LifeOS holds all of it: the
          plan, the workout, the habit and the money, side by side, so you stop
          switching and start noticing.
        </p>
      </section>

      <section className="product" aria-labelledby="product-title">
        <div className="product-head">
          <span className="l-eyebrow">
            <i /> The Today screen
          </span>
          <h2 id="product-title">It fills in as your day does.</h2>
        </div>
        <div className="product-perspective">
          <div className="product-stage">
            <AppFrame moving={moving} />
          </div>
        </div>
      </section>

      <SpacesStory />

      <section className="day" id="day" aria-labelledby="day-title">
        <header className="day-head">
          <span className="l-eyebrow">
            <i /> A day with LifeOS
          </span>
          <h2 id="day-title">Four moments. One app.</h2>
        </header>
        <div className="day-cards">
          {DAY.map(
            ({ time, part, space, icon: Icon, title, body, lines }, index) => (
              <article
                className="day-card"
                data-space={space}
                key={time}
                style={{ '--n': index }}
              >
                <div className="day-card-in">
                  <div className="day-time">
                    <span>{part}</span>
                    <b>{time}</b>
                  </div>
                  <div className="day-copy">
                    <span className="day-icon" aria-hidden="true">
                      <Icon size={20} />
                    </span>
                    <h3>{title}</h3>
                    <p>{body}</p>
                  </div>
                  <ul className="day-lines" aria-hidden="true">
                    {lines.map((line) => (
                      <li key={line}>{line}</li>
                    ))}
                  </ul>
                </div>
              </article>
            ),
          )}
        </div>
      </section>

      <section className="money" id="money" aria-labelledby="money-title">
        <div className="money-inner">
          <header className="money-head">
            <span className="l-eyebrow">
              <i /> Money &amp; khata
            </span>
            <h2 id="money-title">Down to the last rupee.</h2>
            <p>Six tools that sit behind the Money space.</p>
          </header>
          <div className="money-track">
            {MONEY.map(({ icon: Icon, title, body, visual }, index) => (
              <article className="money-panel" key={title}>
                <span className="money-num">
                  {String(index + 1).padStart(2, '0')}
                </span>
                <span className="money-icon" aria-hidden="true">
                  <Icon size={20} />
                </span>
                <h3>{title}</h3>
                <p>{body}</p>
                <MoneyVisual kind={visual} />
              </article>
            ))}
          </div>
        </div>
      </section>

      <Marquee look={look} />
    </>
  );
});

/**
 * The signed-out page. All sign-in behaviour stays in App.jsx: `onDemo` starts the
 * demo account and `children` is the sign-in panel, shown in the closing section.
 */
export default function Landing({ mode, moving, busy, onDemo, children }) {
  const look = useLook();
  const hero = HERO[look] ?? HERO.classic;
  const rootRef = useRef(null);
  const progressRef = useRef(0);
  const [preload] = useState(() => shouldPreload(moving));
  const [intro, setIntro] = useState(!preload);
  useLandingMotion(rootRef, { moving, intro, progressRef, look });

  return (
    <div
      className="landing"
      data-look-hero={look}
      ref={rootRef}
      data-intro={moving ? 'pending' : 'done'}
    >
      {preload && moving && <Preloader onDone={() => setIntro(true)} />}
      {moving && <Cursor />}

      <header className="l-nav">
        <Brand />
        <nav className="l-links" aria-label="Page">
          <a href="#spaces">Spaces</a>
          <a href="#day">A day</a>
          <a href="#money">Money</a>
        </nav>
        <div className="l-tools">
          <LookMenu />
          <ThemeToggle />
          <a className="l-signin" href="#signin">
            Sign in
          </a>
        </div>
      </header>

      <main>
        <section className="hero" data-enter aria-labelledby="hero-title">
          <HeroScene mode={mode} moving={moving} progressRef={progressRef} />
          <span className="hero-stripes" aria-hidden="true" />
          <div className="hero-type">
            <span className="l-eyebrow" data-hero-in>
              <i /> {hero.eyebrow}
            </span>
            {/* Keyed: a look change swaps the whole title, never text that SplitText has split. */}
            <h1 className="hero-title" id="hero-title" key={look}>
              {hero.title}
            </h1>
            <div className="hero-foot">
              <p className="hero-sub" data-hero-in>
                {hero.sub}
              </p>
              <div className="hero-actions" data-hero-in>
                <button
                  type="button"
                  className="l-btn l-btn-primary"
                  data-magnetic
                  data-cursor="Go"
                  onClick={onDemo}
                  disabled={busy}
                >
                  <span>Try the demo</span>
                  <ArrowRight size={18} />
                </button>
                <a className="l-btn l-btn-ghost" href="#signin" data-magnetic>
                  <span>Sign in or create an account</span>
                </a>
              </div>
              <p className="hero-note" data-hero-in>
                No sign-up for the demo. A private sample account, deleted
                within 24 hours.
              </p>
            </div>
          </div>
          <a className="hero-scroll" href="#manifesto" data-hero-in>
            <ArrowDownRight size={16} /> Scroll
          </a>
        </section>

        <Story moving={moving} look={look} />

        <section className="close" id="signin" aria-labelledby="close-title">
          <h2 className="giant-line" id="close-title" key={look}>
            {hero.close}
          </h2>
          <div className="close-grid">
            <div className="close-copy">
              <p>
                Tick one routine, log one expense, write one note. LifeOS keeps
                the rest of the day in view.
              </p>
              <button
                type="button"
                className="l-btn l-btn-primary l-btn-big"
                data-magnetic
                data-cursor="Go"
                onClick={onDemo}
                disabled={busy}
              >
                <span>Open the demo account</span>
                <ArrowRight size={20} />
              </button>
              <p className="close-note">
                Or sign in on the right. Web and Android share one account.
              </p>
            </div>
            {children}
          </div>
        </section>
      </main>

      <footer className="l-foot">
        <Brand />
        <span>Notes, gym, routines and money in one place.</span>
        <span className="l-foot-mono">Web · Android</span>
      </footer>
    </div>
  );
}
