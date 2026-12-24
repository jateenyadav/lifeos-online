/**
 * Turns the names people use ("bench press", "roti") into the app's own exercises and foods
 * (shared/gym). Certain matches are used; unsure ones come back as suggestions for the AI.
 */
import { readFile } from 'node:fs/promises';

const file = (name) =>
  new URL(`../../../shared/gym/${name}.json`, import.meta.url);
const cache = new Map();
/** Read once, the first time someone needs it. A failed read is tried again next time. */
function load(name, pick) {
  if (!cache.has(name))
    cache.set(
      name,
      readFile(file(name), 'utf8')
        .then((text) => pick(JSON.parse(text)))
        .catch((error) => {
          cache.delete(name);
          throw error;
        }),
    );
  return cache.get(name);
}
const loadExercises = () =>
  load('exercises', (data) =>
    data.exercises.map(({ id, name }) => ({ id, name })),
  );
const loadFoods = () => load('foods-in', (data) => data.foods);

/** What people usually mean by the short name. */
const usualExercises = {
  'bench press': 'Barbell_Bench_Press_-_Medium_Grip',
  'incline bench press': 'Barbell_Incline_Bench_Press_-_Medium_Grip',
  squat: 'Barbell_Squat',
  'back squat': 'Barbell_Squat',
  deadlift: 'Barbell_Deadlift',
  'overhead press': 'Standing_Military_Press',
  'shoulder press': 'Dumbbell_Shoulder_Press',
  'lat pulldown': 'Wide-Grip_Lat_Pulldown',
  'barbell row': 'Bent_Over_Barbell_Row',
  'bent over row': 'Bent_Over_Barbell_Row',
  'bicep curl': 'Dumbbell_Bicep_Curl',
  'lateral raise': 'Side_Lateral_Raise',
  'side lateral raise': 'Side_Lateral_Raise',
  'calf raise': 'Standing_Calf_Raises',
  'hip thrust': 'Barbell_Hip_Thrust',
  lunge: 'Dumbbell_Lunges',
  cycling: 'Bicycling',
  dip: 'Dips_-_Triceps_Version',
  'jump rope': 'Rope_Jumping',
  skipping: 'Rope_Jumping',
};
const usualFoods = {
  roti: 'in:roti_chapati_plain',
  chapati: 'in:roti_chapati_plain',
  phulka: 'in:roti_chapati_plain',
  dal: 'in:plain_dal_moong_arhar',
  rice: 'in:steamed_rice',
  curd: 'in:curd_dahi',
  dahi: 'in:curd_dahi',
  dosa: 'in:plain_dosa',
  egg: 'in:boiled_egg',
  chai: 'in:chai_with_sugar',
  tea: 'in:chai_with_sugar',
  coffee: 'in:coffee_with_milk_and_sugar',
  milk: 'in:toned_milk',
};

/** "Push-Ups" and "pushup" read the same: lower case, one word style, no plural s. */
const words = (name) =>
  String(name)
    .toLowerCase()
    .replace(/\b(push|pull|chin|sit|step)[\s-]?(ups?)\b/g, '$1$2')
    .replace(/['’]/g, '')
    .split(/[^\p{L}\p{M}\p{N}]+/u)
    .filter(Boolean)
    .map((word) =>
      word.length > 3 && word.endsWith('s') && !word.endsWith('ss')
        ? word.slice(0, -1)
        : word,
    );
const plain = (name) => words(name).join(' ');
const shortcuts = (usual) =>
  new Map(Object.entries(usual).map(([name, id]) => [plain(name), id]));
const exerciseShortcuts = shortcuts(usualExercises);
const foodShortcuts = shortcuts(usualFoods);

/**
 * → { match } when it is certain, else { suggestions: [names] }.
 * Certain: the same id or name, the usual meaning, or the only close name. One word alone is
 * not enough for a close name: "water" is not Coconut water.
 */
function pick(query, items, usual) {
  const byId = items.find((item) => item.id === query);
  if (byId) return { match: byId };
  const wanted = plain(query);
  if (!wanted) return { suggestions: [] };
  const same = items.find((item) => plain(item.name) === wanted);
  if (same) return { match: same };
  const usualItem = items.find((item) => item.id === usual.get(wanted));
  if (usualItem) return { match: usualItem };
  const asked = words(query);
  const scored = items
    .map((item) => {
      const has = words(item.name);
      const hits = asked.filter((word) => has.includes(word)).length;
      return { item, hits, extra: has.length - hits };
    })
    .filter((row) => row.hits)
    .sort((a, b) => b.hits - a.hits || a.extra - b.extra);
  const [first, second] = scored;
  if (
    first?.hits === asked.length &&
    first.extra <= (asked.length > 1 ? 1 : 0) &&
    !(second?.hits === first.hits && second.extra === first.extra)
  )
    return { match: first.item };
  return { suggestions: scored.slice(0, 6).map((row) => row.item.name) };
}

export async function findExercise(query, own = []) {
  return pick(query, [...own, ...(await loadExercises())], exerciseShortcuts);
}
export async function findFood(query, own = []) {
  return pick(query, [...own, ...(await loadFoods())], foodShortcuts);
}

/** Names for saved exercise ids. */
export async function exerciseNames(own = []) {
  const all = new Map(
    [...(await loadExercises()), ...own].map((item) => [item.id, item.name]),
  );
  return (id) => all.get(id) ?? id.replaceAll('_', ' ');
}
