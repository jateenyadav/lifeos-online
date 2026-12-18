// gsap is fetched on demand so it stays out of the sign-in bundle.
let loading = null;
export function preloadMotion() {
  loading ??= import('gsap').catch(() => {
    loading = null;
  });
  return loading;
}
