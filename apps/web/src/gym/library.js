import { useCallback, useEffect, useMemo, useState } from 'react';

/*
 * The built-in exercise and food lists (public/gym/*.json, docs/GYM.md §2).
 * Fetched once, lazily, the first time a screen needs them.
 */
const base = () => import.meta.env?.BASE_URL ?? '/';
const cache = new Map();

function load(name) {
  if (!cache.has(name)) {
    const promise = fetch(`${base()}gym/${name}.json`)
      .then((response) => {
        if (!response.ok) throw new Error('not ok');
        return response.json();
      })
      .catch(() => {
        cache.delete(name);
        throw new Error(
          'The exercise and food lists could not load. Check your connection and try again.',
        );
      });
    cache.set(name, promise);
  }
  return cache.get(name);
}
export const loadExercises = () => load('exercises');
export const loadFoods = () => load('foods-in');
/** Test helper */
export const resetLibrary = () => cache.clear();

function useJson(loader) {
  const [state, setState] = useState({ data: null, error: '' });
  const [again, setAgain] = useState(0);
  useEffect(() => {
    let live = true;
    loader()
      .then((data) => live && setState({ data, error: '' }))
      .catch(
        (failure) => live && setState({ data: null, error: failure.message }),
      );
    return () => {
      live = false;
    };
  }, [loader, again]);
  const retry = useCallback(() => setAgain((n) => n + 1), []);
  return { ...state, retry };
}

/** Dataset exercises plus the user's own ones (synced `exercise` records). */
export function useExercises(store) {
  const { data, error, retry } = useJson(loadExercises);
  const custom = store.list('exercise');
  return useMemo(() => {
    const mine = custom.map((row) => ({
      id: row.id,
      name: row.name,
      category: row.category,
      equipment: row.equipment ?? null,
      level: null,
      primaryMuscles: row.primaryMuscles ?? [],
      secondaryMuscles: row.secondaryMuscles ?? [],
      instructions: row.instructions ?? [],
      notes: row.notes ?? '',
      images: [],
      custom: true,
    }));
    const list = [...mine, ...(data?.exercises ?? [])];
    return {
      list,
      byId: new Map(list.map((e) => [e.id, e])),
      imageBase: data?.imageBase ?? '',
      loading: !data && !error,
      error,
      retry,
    };
  }, [data, error, retry, custom]);
}

/** Built-in foods plus "My foods". */
export function useFoods(store) {
  const { data, error, retry } = useJson(loadFoods);
  const custom = store.list('food');
  return useMemo(() => {
    const mine = custom.map((row) => ({
      ...row,
      custom: true,
      group: 'My foods',
    }));
    const list = [...mine, ...(data?.foods ?? [])];
    return {
      list,
      byId: new Map(list.map((f) => [f.id, f])),
      loading: !data && !error,
      error,
      retry,
    };
  }, [data, error, retry, custom]);
}

export const exerciseName = (library, id) =>
  library.byId.get(id)?.name ?? id.replaceAll('_', ' ');
