# Gym space (contract)

This is the shared contract for the new **Gym** space. The phone app, the website and the
server all follow it. If code and this file disagree, fix the code (or update this file on purpose).

Goal: help a person keep going with the gym and eat enough, with as little typing as possible.
Rules for the whole space:

- No shame. A missed day never shows red, never says "failed", and never resets everything.
- Small wins count. A 10-minute "Quick session" is a real session and ticks the day.
- Food is about **eating enough and getting protein**. It is never a tool for very low intake (see §6).
- The repo is public. Never commit personal data: no real names, weights or notes in tests or demo data.

## 1. Where data lives

- **Phone (Flutter):** the main copy, in its own local database (drift, file `lifeos_gym.sqlite`).
  Works offline at the gym.
- **Server:** a copy of every record, synced with `POST /api/gym/sync` (§4). The website reads and
  writes through the same endpoint.
- **Google Drive:** the phone also writes an encrypted backup file `lifeos-gym-backup.json` to the
  user's Drive app folder, using the same Drive sign-in as Money (SpendSense).
- **Health data** (steps, heart rate, calories burned) is read on the phone from Health Connect
  and synced as `health` records, so the website can show it. The website never edits it.

## 2. Shared static data (do not edit by hand)

Source files live in `shared/gym/`. Run `node scripts/gym-data.mjs` to copy them into:

- `apps/mobile/assets/gym/` (Flutter asset)
- `apps/web/public/gym/` (served as `/gym/exercises.json`, `/gym/foods-in.json`)

Files:

- `exercises.json`: `{ source, imageBase, exercises: [...] }`, 876 exercises from
  free-exercise-db (The Unlicense, public domain). Each exercise:
  `id, name, category, equipment, level, mechanic, force, primaryMuscles[], secondaryMuscles[],
instructions[], images[]` (each image is a path such as `Barbell_Squat/0.jpg`).
  Image URL = `imageBase + images[i]` (jsDelivr CDN, CORS open). Two images per exercise
  (start and end position): show them as a 2-frame loop or side by side.
  Pictures load from the internet and are cached; the phone has a "Save pictures for offline"
  action for the user's own exercises.
- `foods-in.json`: `{ note, foods: [...] }`, 143 common Indian and everyday foods. Each food:
  `id ("in:roti_chapati_plain"), name, group, serving, grams, kcal, proteinG, carbsG, fatG`
  per one serving. Values are estimates; the UI says "approx".

Built-in ids: exercises use the dataset `id`; built-in foods use `in:...`.
User-made exercises and foods use UUID v4 ids and are synced records.
Open Food Facts items (barcode, phone only) are saved as a custom `food` record with `barcode` set.

## 3. Records

Every synced record has the same envelope:

```json
{
  "col": "session",
  "id": "uuid-or-key",
  "updatedAt": 1764825600000,
  "deleted": false,
  "data": {}
}
```

- `id`: UUID v4 (lowercase) made by the client, except `profile` (id `"me"`), `day` and `health` (id = the
  date `YYYY-MM-DD`).
- `updatedAt`: client time in ms when the record was last changed. Last write wins (§4).
- `deleted: true` is a tombstone. `data` may then be `{}`; the server stores and returns tombstones with `data: {}`.
- Weights are always stored in **kg** (numbers, up to 1 decimal; the server rounds extra decimals). The UI may show lb
  (1 kg = 2.20462 lb).
- Dates are local calendar days `YYYY-MM-DD`. Times are `HH:mm` (local). Instants are ISO strings.

Collections (`col`) and `data` shapes (server validates these with zod; unknown keys are rejected):

1. `profile` (id `me`):
   `sex: 'male'|'female'|null, birthYear: int 1920..now-10 | null, heightCm: 100..250 | null,
weightKg: 25..300 | null, activity: 'low'|'light'|'moderate'|'high' (default 'light'),
goal: 'maintain'|'lose'|'gain' (default 'maintain'), stepGoal: int 1000..50000 (default 8000),
gymDaysPerWeek: int 1..7 (default 4), units: 'kg'|'lb' (default 'kg'),
restSeconds: int 15..600 (default 90), nudge: 'firm'|'gentle'|'fun' (default 'firm')`
2. `exercise` (user-made only):
   `name (1..80), category (one of the dataset categories), equipment (string|null),
primaryMuscles: string[] (max 6), secondaryMuscles: string[] (max 6), instructions: string[] (max 20, each max 300),
notes: string max 1000`
3. `template` (a saved routine, for example "Push day"):
   `name (1..60), items: [{ exerciseId, sets: int 1..10, reps: int 1..100 | null, weightKg: number|null }] (max 30)`
4. `session` (one workout):
   `date, title (1..80), type: 'Strength'|'Cardio'|'Mobility'|'Other', startedAt: ISO|null, endedAt: ISO|null,
quick: bool (10-minute version), note: string max 2000,
entries: [{ exerciseId, note: string max 500,
  sets: [{ reps: int 0..200 | null, weightKg: 0..1000 | null, durationSec: int 0..86400 | null,
           distanceM: 0..200000 | null, warmup: bool, done: bool }] (max 30) }] (max 40),
avgHr: int 30..230 | null, maxHr: int 30..230 | null,
kcal: int 0..5000 | null, kcalSource: 'hr'|'met'|'watch'|'manual'|null`
5. `food` (user-made food): `name (1..80), serving (1..40), grams: number|null, kcal 0..5000,
proteinG, carbsG, fatG (0..500 each), barcode: string max 32 | null`
6. `meal` (one thing eaten): `date, time: HH:mm, slot: 'breakfast'|'lunch'|'snack'|'dinner',
foodId: string (in:... | uuid), name (copy), qty: 0.25..20 (servings),
kcal, proteinG, carbsG, fatG` (totals for this qty, copied at log time so later edits to the
   food do not change history)
7. `day` (id = date): `gym: bool, food: bool, steps: bool, note: string max 2000`.
   `gym` is also true when any session exists that day; the user can tick it by hand for training
   done elsewhere. `steps` is ticked automatically when steps ≥ stepGoal. `food` is "I ate
   properly today" (hand tick).
8. `health` (id = date, written only by the phone): `steps: int, activeKcal: int|null,
totalKcal: int|null, avgHr: int|null, restingHr: int|null, maxHr: int|null,
distanceM: int|null, source: 'health_connect'|'phone'|'manual', syncedAt: ISO`
9. `body` (optional, weekly at most is encouraged): `date, weightKg: 25..300, waistCm: 40..200 | null`

Limits: at most 20,000 records per user per collection (tombstones count; only new records are
refused at the limit, updates always work); `data` JSON at most 64 KB per record.

## 4. Sync API

All routes need the signed-in session (same as `/api/workspaces`). Rate limit like money.

`POST /api/gym/sync`

```json
{
  "cursor": 0,
  "changes": [
    { "col": "...", "id": "...", "updatedAt": 0, "deleted": false, "data": {} }
  ]
}
```

Server steps:

1. Validate every change (envelope + `data` schema for its `col`; tombstones skip `data`).
   Max 500 changes per call and a 2 MB body (send fewer changes when records are large).
   One bad change → 400 with `{ error, index }`, nothing saved. Clients then park that one change
   (keep the local copy, mark it "not synced: <error>", stop resending it) and resend the rest, so one
   bad record never blocks syncing. Going over the 20,000 limit is
   also a 400 with the `index` of the first change that does not fit.
2. For each change: if the stored record has `updatedAt` greater than **or equal to** the incoming
   one, keep the stored one (last write wins; on a tie the stored copy stays, so resending a change
   does nothing); else save it and give it the next per-user `seq` number. Inside one call the
   newest change for a record wins. A `health` change (tombstones too) is accepted only from the
   phone (header `X-LifeOS-Client: mobile`); otherwise 400 with its `index`.
3. Reply with every record of this user whose `seq > cursor`, ordered by `seq`, at most 1000:

```json
{
  "cursor": 42,
  "more": false,
  "changes": [
    { "col": "...", "id": "...", "updatedAt": 0, "deleted": false, "data": {} }
  ]
}
```

The client keeps calling with the new cursor while `more` is true. Records the client just sent
come back too (that is fine, the client applies by last-write-wins as well). When pulling, a
client replaces its local copy when the server copy's `updatedAt` is greater than or equal to the
local one (the server copy wins a tie, so both sides end up the same).

Storage: one Mongo collection `gymrecords` with `{ userId, col, id, updatedAt, deleted, data, seq }`,
unique index `{ userId, col, id }`, index `{ userId, seq }`, plus a per-user counter
(`gymcounters`, `$inc`). Tombstones whose `updatedAt` is older than 90 days are purged once a day. Account deletion removes
both. Tests use an in-memory store with the same behaviour.

`GET /api/gym/summary?from=YYYY-MM-DD&to=YYYY-MM-DD` is NOT needed: the web computes from synced records.

## 5. Formulas (same results on phone and web)

Use these exact formulas. Test vectors below must pass in both apps.

1. **Estimated 1-rep max (Epley):** `e1rm = reps == 1 ? w : w * (1 + reps / 30)`, only for
   1 ≤ reps ≤ 12 (else no estimate). Warm-up sets never count. Show 1 decimal.
   - 100 kg × 5 → 116.7; 80 × 1 → 80; 60 × 13 → none.
2. **Volume:** sum of `weightKg × reps` over done, non-warm-up sets. Weekly volume per muscle
   uses the exercise's primary muscles.
3. **Personal best (PR):** a set is a PR when its e1RM beats every earlier e1RM for that exercise
   (or the heaviest weight for that rep count). Show a small celebration, once per set.
4. **Age:** `currentYear − birthYear`.
5. **BMR (Mifflin-St Jeor):** `10·kg + 6.25·cm − 5·age + (male ? 5 : female ? −161 : −78)` (sex not set → the midpoint −78).
   - male 75 kg, 175 cm, 28 → 1708.75. female 50 kg, 155 cm, 28 → 1167.75.
6. **Daily energy (TDEE) estimate:** `BMR × {low 1.2, light 1.375, moderate 1.55, high 1.725}`.
   - male above, moderate → 2648.6.
7. **Calorie target:** maintain = TDEE; gain = TDEE + 300;
   lose = TDEE − min(500, 0.2 × TDEE). Then **floor**: `max(target, BMR, male ? 1500 : 1200)`
   (unknown sex → 1500). Round to the nearest 10.
   - male moderate lose → 2148.6 → 2150. female 50/155/28 low lose → 1121.0 → floor 1200.
8. **Protein target:** `1.6 g × kg` (show as a range 1.2 to 2.0 g × kg). 75 kg → 120 g.
9. **Workout calories:**
   - If the session has `avgHr ≥ 90` and profile has sex, weight and age → Keytel (kcal/min):
     male `(−55.0969 + 0.6309·HR + 0.1988·kg + 0.2017·age) / 4.184`,
     female `(−20.4022 + 0.4472·HR − 0.1263·kg + 0.074·age) / 4.184`, min 0, × minutes.
     `kcalSource = 'hr'`. Test: male HR 140, 75 kg, 28 y, 30 min → 385.7; female HR 140, 60 kg, 28 y, 30 min → 263.1.
   - Else MET: `kcal = MET × kg × hours`; MET Strength 3.5, Cardio 7.0,
     Mobility 2.5, Other 3.5. `kcalSource = 'met'`. Test: Strength, 75 kg, 45 min → 196.9.
   - If the watch recorded an exercise session that overlaps (Health Connect), prefer its calories: `'watch'`.
   - Unknown weight → use 70 kg and show "estimate".
10. **Steps calories (only when no active calories from the watch):** `steps × kg × 0.0005`.
    8000 steps, 75 kg → 300.
11. **Calories burned today:** `BMR + active`, where active = Health Connect `activeKcal` if present,
    else steps calories + sum of today's session kcal.

## 6. Food safety rules (must ship)

- Never offer a target below the floor in §5.7. The goal picker says "Lose slowly", not "Cut".
- If a past day (or today after 21:00) has eaten kcal below BMR and at least one meal logged, show
  one calm line: "You ate less than your body uses at rest today. Have a proper meal." No praise for
  low intake, ever.
- Over target is shown in a neutral colour with "That's okay. Next meal, back to normal."
  Never red, never "over budget".
- Weight is optional and lives under Progress → Body. Charts show the 7-day average. There is no
  daily weigh-in reminder.
- Copy never says "cheat meal", "earn your food", "burn it off" or "punish".

## 7. Motivation features (both apps unless noted)

1. **Today card:** gym tick, steps ring (steps / stepGoal), food (eaten vs target, protein vs target),
   calories burned, quick note for the day, and a one-line nudge in the chosen tone. Firm lines, for
   example: "No deals today. Clothes on. Ten minutes." / "Show up first. Decide later."
2. **Calendar:** month grid with up to 3 dots per day (gym, steps, food) and the day note.
   **Week streak** = consecutive weeks (Mon–Sun) with gym days ≥ gymDaysPerWeek; the current week
   never breaks the streak until it ends. Also show "gym days this month".
3. **Quick session (10 min):** one tap starts a session with `quick: true`, a short body-weight
   list (squats, push-ups, plank) and a 10-minute timer. It ticks the day like any session.
4. **Progress:** e1RM and best weight over time per exercise; weekly volume; sessions per week;
   steps per day (phone data); calories eaten vs burned per day; optional body weight (7-day average).
5. **Phone only:** rest timer with vibration after each set (profile.restSeconds), "same as last
   time" pre-fill for every exercise, PR celebration, Health Connect sync, phone step counter,
   barcode scan (Open Food Facts), Drive backup, and an evening reminder notification at the time
   the user picks (default 19:00) if no session or tick yet ("Clothes on. Ten minutes.").

## 8. Health data on the phone

- Use Health Connect (Android 9+; Android 14+ has it built in). Read: Steps, ActiveCaloriesBurned,
  TotalCaloriesBurned, HeartRate, RestingHeartRate, Distance, ExerciseSession. Ask only for read
  permissions, with a screen that explains why before the system prompt. Include the
  privacy-policy intent filter Health Connect requires.
- The CMF Watch Pro 2 writes to Health Connect from the watch's phone app (Nothing X or CMF Watch
  app: Settings → Health Connect → allow). The app shows these steps in "Connect your watch".
- Fallback when Health Connect has no steps for today: the phone's own step counter
  (`ACTIVITY_RECOGNITION`, `TYPE_STEP_COUNTER`), counted from midnight; `source: 'phone'`.
- A session's `avgHr`/`maxHr` are filled from Health Connect heart-rate samples between
  `startedAt` and `endedAt` when available.
- Sync health for the last 7 days on app open and pull-to-refresh, and once in the background
  each day if allowed.

## 9. Where it shows

- Phone: a new **Gym** item in the bottom bar (the existing Workouts journal stays under Habits
  as "Old workout journal"). Tabs inside Gym: Today, Workout, Food, Progress, Calendar.
- Web: a new **Gym** space in the sidebar (`#gym`, with `#gym/workout`, `#gym/food`,
  `#gym/progress`, `#gym/calendar`, `#gym/exercises`). The old Workouts space stays.
- Today (both apps): a small Gym card linking to the space.
