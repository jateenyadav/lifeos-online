/*
 * What this browser remembers about signing in. Never the session itself: that is an HttpOnly
 * cookie the page cannot read. Only "somebody is signed in here", so a slow server is shown as
 * "opening" and not as the sign-in page.
 */
const SIGNED_IN = 'lifeos.signedIn';
const CONNECT = 'lifeos.connect';

const safely = (action, fallback = null) => {
  try {
    return action();
  } catch {
    return fallback; // storage is blocked (private window): LifeOS works without it
  }
};
export const wasSignedIn = () =>
  safely(() => localStorage.getItem(SIGNED_IN) === '1', false);
export const rememberSignedIn = (yes) =>
  safely(() =>
    yes
      ? localStorage.setItem(SIGNED_IN, '1')
      : localStorage.removeItem(SIGNED_IN),
  );

/**
 * An AI app sent the person here to allow it: /?connect=<id> (docs/CONNECT_AI.md). The id is kept
 * for this tab, so it survives signing in, and leaves the address bar.
 */
export function takeConnectRequest() {
  const url = new URL(window.location.href);
  const id = url.searchParams.get('connect');
  if (id && /^[\w-]{43}$/.test(id)) {
    url.searchParams.delete('connect');
    window.history.replaceState(null, '', url);
    safely(() => sessionStorage.setItem(CONNECT, id));
    return id;
  }
  return safely(() => sessionStorage.getItem(CONNECT));
}
export const endConnectRequest = () =>
  safely(() => sessionStorage.removeItem(CONNECT));
