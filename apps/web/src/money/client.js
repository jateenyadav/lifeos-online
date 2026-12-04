import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useRef,
  useState,
} from 'react';
import { apiRequest } from '../api.js';
import { categoryBook } from './format.js';

/**
 * Shared plumbing for the Money space: one call() that adds /money, a refresh counter,
 * the phone sync status and the user's categories.
 */
export const MoneyContext = createContext(null);

/** How often the sync status is checked while a Money page is open and visible. */
export const SYNC_POLL_MS = 30000;
const fallbackBook = categoryBook(null);

export function useMoneyClient(onSessionExpired) {
  const expired = useRef(onSessionExpired);
  useEffect(() => {
    expired.current = onSessionExpired;
  }, [onSessionExpired]);
  const [version, setVersion] = useState(0);
  const call = useCallback(async (path, options = {}) => {
    try {
      return await apiRequest(`/money${path}`, options);
    } catch (failure) {
      if (failure.status === 401) expired.current?.();
      throw failure;
    }
  }, []);
  const refresh = useCallback(() => setVersion((value) => value + 1), []);

  // Phone sync (docs/MONEY_SYNC.md §6): poll GET /sync/status; a new seq means the phone
  // (or another tab) changed money records, so every Money view reloads.
  const [sync, setSync] = useState(null);
  const [syncVersion, setSyncVersion] = useState(0);
  const seenSeq = useRef(null);
  const checking = useRef(null);
  const checkSync = useCallback(
    ({ quiet = false } = {}) => {
      if (checking.current) return checking.current;
      checking.current = call('/sync/status')
        .then((status) => {
          if (!status || typeof status !== 'object') return;
          const changed =
            seenSeq.current !== null && status.seq !== seenSeq.current;
          seenSeq.current = status.seq ?? null;
          setSync(status);
          if (changed && !quiet) {
            setSyncVersion((value) => value + 1);
            setVersion((value) => value + 1);
          }
        })
        .catch(() => {
          // An older server or a network blip: no status line, nothing else changes.
        })
        .finally(() => {
          checking.current = null;
        });
      return checking.current;
    },
    [call],
  );
  useEffect(() => {
    void checkSync();
    const visible = () => document.visibilityState !== 'hidden';
    const timer = setInterval(() => {
      if (visible()) void checkSync();
    }, SYNC_POLL_MS);
    const onFocus = () => void checkSync();
    const onVisible = () => {
      if (visible()) void checkSync();
    };
    window.addEventListener('focus', onFocus);
    document.addEventListener('visibilitychange', onVisible);
    return () => {
      clearInterval(timer);
      window.removeEventListener('focus', onFocus);
      document.removeEventListener('visibilitychange', onVisible);
    };
  }, [checkSync]);

  // Categories change only on the phone, so they reload when the sync seq moves.
  const [categoryData, setCategoryData] = useState(null);
  useEffect(() => {
    let live = true;
    call('/categories')
      .then((result) => live && setCategoryData(result))
      .catch(() => {
        // Keep the fixed list (categoryBook fallback).
      });
    return () => {
      live = false;
    };
  }, [call, syncVersion]);
  const categories = useMemo(() => categoryBook(categoryData), [categoryData]);

  return { call, version, refresh, sync, checkSync, categories };
}

export const useMoney = () => useContext(MoneyContext);

/** The user's categories (see categoryBook in format.js). */
export const useCategories = () =>
  useContext(MoneyContext)?.categories ?? fallbackBook;

/** The phone sync status, or null while unknown. */
export const useSync = () => useContext(MoneyContext)?.sync ?? null;

/** Loads a GET path and reloads it whenever the path or the shared version changes. */
export function useLoad(path) {
  const { call, version } = useMoney();
  const [again, setAgain] = useState(0);
  const key = path ? `${path}|${version}|${again}` : null;
  const [state, setState] = useState({ data: null, error: '', key: null });
  useEffect(() => {
    if (!key) return undefined;
    const controller = new AbortController();
    call(path, { signal: controller.signal })
      .then((data) => {
        if (!controller.signal.aborted) setState({ data, error: '', key });
      })
      .catch((failure) => {
        if (!controller.signal.aborted)
          setState((previous) => ({
            ...previous,
            error: failure.message,
            key,
          }));
      });
    return () => controller.abort();
  }, [key, path, call]);
  return {
    data: state.data,
    error: state.error,
    loading: Boolean(key) && state.key !== key,
    reload: () => setAgain((value) => value + 1),
  };
}

/** Runs one change at a time and reports errors in plain words. */
export function useAction() {
  const { call, refresh, checkSync } = useMoney();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const locked = useRef(false);
  const run = useCallback(
    async (path, options, { keep = false } = {}) => {
      if (locked.current) return null;
      locked.current = true;
      setBusy(true);
      setError('');
      try {
        const result = await call(path, options);
        if (!keep) {
          // Our own write moved the sync seq: note the new seq first, so the next status
          // check does not reload everything a second time.
          await checkSync?.({ quiet: true });
          refresh();
        }
        return result ?? true;
      } catch (failure) {
        setError(failure.message);
        return null;
      } finally {
        locked.current = false;
        setBusy(false);
      }
    },
    [call, refresh, checkSync],
  );
  return { run, busy, error, setError };
}

/** Builds a query string, skipping empty values. */
export function query(params) {
  const search = new URLSearchParams();
  for (const [key, value] of Object.entries(params))
    if (value !== '' && value != null && value !== false)
      search.set(key, value === true ? '1' : value);
  const text = search.toString();
  return text ? `?${text}` : '';
}
