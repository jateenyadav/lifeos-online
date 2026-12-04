# LifeOS looks: Beast Mode + Level Up

LifeOS has three looks. You pick one in Settings; it is saved on the device.

| Look id  | Name        | Default | Mode       |
|----------|-------------|---------|------------|
| `beast`  | Beast Mode  | yes     | light + dark |
| `arcade` | Level Up    |         | light + dark |
| `classic`| Classic     |         | current light/dark look, unchanged |

Every look has a light and a dark version and follows the same Light / Dark / System
switch (default System). Classic keeps everything exactly as it is today.
(Update 2026-12-04: Beast Mode and Level Up were first dark-only; the user asked for
light versions, see §1b.)

The live reference for both looks is `docs/design/looks-board.html` (open it in a
browser; sections 1 and 5). Match its colours, type, borders, shadows and motion.
It is a mock: copy the *style*, not its layout code.

## 1. Tokens

### Beast Mode (`beast`)
- Background `#0B0B0B`, surface `#151515`, raised `#1B1B1B`, line `#262626`, text `#F4F4F4`, muted `#8A8A8A`.
- Accent (primary) acid lime `#D4FF00`, ink on accent `#0B0B0B`.
- Hot accent (records, streaks, celebrations) `#FF3D00`.
- Display font **Anton** (UPPERCASE headings, big numbers). Body font **Archivo** 500/700/900.
- Corners 4–6px. Cards: surface + 4px lime left border. The hero/"Go" card is solid lime with black text, skewed −4°.
- Primary buttons: lime, black text, UPPERCASE, letter-spacing .06em, skew −6°, 4px radius. Hover: 2px dark gap + 2px lime ring.
- Progress bars: gradient lime → `#FF3D00`. Rings: lime arc on `#262626` track.
- Decoration: slow outlined marquee of big words behind page headers ("NO ZERO DAYS · SHOW UP · ONE MORE REP"), animated diagonal stripes on the login hero.

### Level Up (`arcade`)
- Background `#140C2B`, surface `#2B1D5C`, deep `#1A1040`, black `#000`, text `#FFFFFF`, muted `#C9BFFF`.
- Yellow `#FFE14D` (headings, level), pink `#FF2E88` (primary buttons), cyan `#5EF0FF` (inputs, rings), green `#7DFF6B` (XP / progress).
- Display font **Press Start 2P** (headings, buttons, labels; small sizes only: 9–16px on phone, up to 40px web headings). Body font **VT323** at 18–22px (it runs small).
- Corners 0. Pixel borders via stacked hard box-shadows (see `.pxb` in the board). No blur, no gradients except stepped bars.
- Bars: stepped (`steps()`), segmented pixels. Rings: cyan, butt caps, animate in steps.
- Decoration: faint CRT scanlines over the page, twinkling star dots, blinking caret on focused inputs, a small hopping pixel lifter sprite on the login hero.
- Copy uses game words (see §4).

Both looks must keep text contrast ≥ 4.5:1, visible focus rings, ≥ 44px touch targets,
and respect reduced motion (web `prefers-reduced-motion`, phone `MediaQuery.disableAnimations`
plus the existing in-app motion setting): no confetti, no marquee, instant values.

## 1b. Light versions

Same type, shapes, motion and copy as the dark versions; only colours change. The loud
accents stay as **fills with black text**; accent-coloured *text* uses the darker ink
listed below so it passes 4.5:1 on light backgrounds.

### Beast Mode light
- Background `#F2F2EC` (concrete), surface `#FFFFFF`, raised `#E9E9E2`, line `#D6D6CC`,
  text `#0B0B0B`, muted `#55554F`.
- Lime `#D4FF00` only as fills (Go card, primary buttons, active tab, ring arc, bars)
  with black text and a 2px `#0B0B0B` outline on buttons/Go card so lime reads on light.
- Lime-as-text / links / small accents: olive ink `#4A5C00`.
- Card left border 4px `#0B0B0B`; active/selected states lime fill.
- Hot accent `#B83200` (text) / `#FF3D00` (fills with black text). Food bars stay
  lime → yellow (never red).
- Ring track `#E2E2DA`; marquee text stroke `#D6D6CC`; login hero stays solid lime with
  black stripes.

### Level Up light (daylight arcade)
- Background `#F1ECFF`, surface `#FFFFFF`, deep `#E4DCFF`, text `#1A1040`, muted `#4A3F7A`.
- Pixel borders stay black (`#000`) hard shadows.
- Yellow `#FFE14D`, pink `#FF2E88`, green `#7DFF6B`, cyan `#5EF0FF` as fills with black
  text. Headings `#1A1040` with a 3–4px `#FF2E88` pixel text-shadow (like the dark logo).
- Cyan-as-text / links / focus: `#006E7F`. XP/green-as-text: `#1F6B12`.
- Inputs: white with black pixel border, text `#1A1040`, caret/focus `#006E7F`.
- Scanlines at `rgba(26,16,64,.05)`; stars become small `#C9BFFF` pixels.

## 2. Motion (both looks)
- Numbers count up (ease-out, ~1.2s) the first time they appear.
- Rings and bars fill from 0 on first view.
- Tapping a tick, finishing a set, finishing a workout or hitting the step goal fires a
  **celebration**: confetti burst from the control (Beast: lime/orange/white squares;
  Level Up: square pixel confetti in yellow/pink/cyan/green, no rotation) and a floating
  word that rises and fades (Beast: "BEAST.", "NEW PR."; Level Up: "+50 XP", "LEVEL UP!").
- Level up (Level Up look): a full-width "LEVEL UP! LVL 13" banner slides in for ~2s.
- Buttons press (scale .96 Beast; pixel shadow flips inset in Level Up).
- Page/tab change: quick slide/fade (≤ 220ms). Nothing loops forever except the subtle
  background decoration, which must be cheap (CSS transform/opacity only).

## 3. XP and levels (shared formula, shown in both looks)
XP is **computed** from existing gym records. It is never stored or synced, never goes
down, and nothing is ever taken away for missing a day or eating more.

Per calendar day (local date), add:
- **100** if a session was finished that day, else **50** if the day's gym tick is on.
- **40** if that day's steps reached the step goal (health record steps ≥ profile stepGoal, or the day's steps tick).
- **30** if the "I ate properly today" tick is on.
- **10** if the day has a note.

Level: start at level 1. Reaching level L needs `50 × L × (L − 1)` total XP
(L2 = 100, L3 = 300, L4 = 600, L5 = 1000, …). Show `XP into level / XP for next level`.

Titles by level: 1–2 Rookie, 3–5 Lifter, 6–9 Grinder, 10–14 Beast, 15+ Legend.

Test vectors:
- No data → XP 0, level 1, 0/100.
- 1 day: finished session + steps goal + ate properly + note = 180 XP → level 2, 80/200.
- 3 days of only gym ticks = 150 XP → level 2, 50/200.
- 300 XP → level 3, 0/300.

Food-safety rules in `docs/GYM.md` §6 still apply. XP is never tied to calories, weight,
or eating less.

## 4. Copy
Short, human, a bit cheeky. No "seamless", "elevate", "unlock", "journey", "empower",
"one calm place", "world of possibilities". No emoji as icons.

Login (web hero + phone header):
- Beast: headline "NO ZERO DAYS." · sub "Your gym, your food, your steps. One app. Now go." · form title "GET IN" · button "LET'S GO" · register "NEW HERE? JOIN" · Google "Continue with Google".
- Level Up: headline "PLAYER 1 READY?" · sub "Daily quests: lift, eat, walk. Earn XP. Level up your life." · form title "> LOG IN" · button "PRESS START" · register "NEW PLAYER" · Google "GOOGLE".
- Classic: keep today's copy except replace "A small beginning. A world of possibilities." with "Built for real days, not perfect ones." and "in one calm place" with "in one place".

Gym Today "Go" card: Beast "YOU SAID YOU WOULD." · Level Up "TODAY'S QUEST: SHOW UP".
Streak: Beast "3 WK STREAK. DON'T BREAK IT." · Level Up "×3 WEEK COMBO".
Steps ring label: Beast "STEPS" · Level Up "STEPS". Food bar label in Level Up: "FUEL".
Empty states: Beast "NOTHING YET. FIX THAT." · Level Up "NO SAVE DATA. START A NEW GAME."

Header greeting: Beast "DAY N" where N = days since the first gym record (or account
creation if no records); Level Up "LVL N TITLE" with the XP bar under it.

## 5. Where it applies
- Web (`apps/web`): `data-look` on `<html>` (`beast` | `arcade` | `classic`), set from
  prefs (`look`, default `beast`). Restyle the login page, the app shell (sidebar, top bar,
  mobile nav), Today, and every Gym page. Other spaces (Money, Notes, Habits) pick up the
  look through the shared tokens and must still look correct (check them; no broken
  contrast), but need no layout changes.
- Phone (`apps/mobile`): `ThemeController.look` (stored key `look`, default `beast`),
  `buildTheme` per look, fonts bundled as assets (OFL, from Google Fonts). Restyle login,
  home shell + bottom nav, Today, all Gym screens. Do not edit `lib/spendsense` (generated).
- A "Look" picker with three cards (small live preview of each) in web Settings/Account
  menu and phone More → Appearance.
