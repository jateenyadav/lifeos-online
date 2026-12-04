/*
 * Celebrations for Beast Mode and Level Up (docs/design/LOOKS.md §2): a confetti burst
 * from the control and a floating word. Classic stays quiet. Nothing runs when the
 * device asks for reduced motion or the in-app Animations switch is off.
 * Everything here is decorative: aria-hidden, pointer-events none, removed when done.
 */
const palettes = {
  beast: ['#d4ff00', '#ff3d00', '#ffffff'],
  arcade: ['#ffe14d', '#ff2e88', '#5ef0ff', '#7dff6b'],
};
/* On the light versions white confetti would vanish: black and navy pixels instead. */
const lightPalettes = {
  beast: ['#d4ff00', '#ff3d00', '#0b0b0b'],
  arcade: ['#ffe14d', '#ff2e88', '#5ef0ff', '#7dff6b', '#1a1040'],
};

const activeLook = () => document.documentElement.dataset.look;

export function motionAllowed() {
  if (document.documentElement.dataset.motion === 'off') return false;
  try {
    return !window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
  } catch {
    return true;
  }
}

let canvas = null;
let context = null;
let parts = [];
let frame = 0;

function ensureCanvas() {
  if (canvas) return context;
  canvas = document.createElement('canvas');
  canvas.className = 'fx-canvas';
  canvas.setAttribute('aria-hidden', 'true');
  context = canvas.getContext?.('2d') ?? null;
  if (!context) {
    canvas = null;
    return null;
  }
  const ratio = window.devicePixelRatio || 1;
  canvas.width = window.innerWidth * ratio;
  canvas.height = window.innerHeight * ratio;
  document.body.appendChild(canvas);
  return context;
}

function stop() {
  cancelAnimationFrame(frame);
  frame = 0;
  parts = [];
  canvas?.remove();
  canvas = null;
  context = null;
}

function step() {
  const ratio = window.devicePixelRatio || 1;
  context.clearRect(0, 0, canvas.width, canvas.height);
  parts = parts.filter((p) => p.life > 0);
  for (const p of parts) {
    p.vy += 0.25;
    p.vx *= 0.985;
    p.x += p.vx;
    p.y += p.vy;
    p.life -= 0.014;
    p.r += p.spin;
    context.globalAlpha = Math.max(0, p.life);
    context.fillStyle = p.c;
    context.save();
    context.translate(p.x * ratio, p.y * ratio);
    if (!p.pixel) context.rotate(p.r);
    const s = p.s * ratio;
    // Level Up: square pixels, no rotation. Beast: small flat strips that spin.
    context.fillRect(-s / 2, -s / 2, s, p.pixel ? s : s * 0.5);
    context.restore();
  }
  if (parts.length) frame = requestAnimationFrame(step);
  else stop();
}

function burst(x, y, look) {
  if (!ensureCanvas()) return;
  const light = document.documentElement.dataset.theme === 'light';
  const colours = (light ? lightPalettes : palettes)[look];
  const pixel = look === 'arcade';
  for (let i = 0; i < 70; i++) {
    const angle = Math.random() * Math.PI * 2;
    const speed = 3 + Math.random() * 6;
    parts.push({
      x,
      y,
      vx: Math.cos(angle) * speed,
      vy: Math.sin(angle) * speed - 4,
      life: 1,
      c: colours[i % colours.length],
      s: pixel ? 6 : 5 + Math.random() * 6,
      r: Math.random() * 6,
      spin: pixel ? 0 : 0.1 + Math.random() * 0.1,
      pixel,
    });
  }
  if (!frame) frame = requestAnimationFrame(step);
}

function floatWord(x, y, word, look) {
  const node = document.createElement('div');
  node.className = 'fx-word';
  node.dataset.look = look;
  node.setAttribute('aria-hidden', 'true');
  node.textContent = word;
  node.style.left = `${x}px`;
  node.style.top = `${y}px`;
  document.body.appendChild(node);
  setTimeout(() => node.remove(), 1200);
}

/** Confetti + a rising word from `target` (an element or a click event). */
export function celebrate(target, word) {
  const look = activeLook();
  if (!palettes[look] || !motionAllowed()) return;
  const element = target?.currentTarget ?? target;
  const rect = element?.getBoundingClientRect?.();
  if (!rect) return;
  const x = rect.left + rect.width / 2;
  const y = rect.top + rect.height / 2;
  burst(x, y, look);
  if (word) floatWord(x, rect.top, word, look);
}

let banner = null;
/** Level Up only: "LEVEL UP! LVL 13" slides in across the top for about 2 s. */
export function showLevelUp(level) {
  if (activeLook() !== 'arcade') return;
  banner?.remove();
  const node = document.createElement('div');
  node.className = 'fx-levelup';
  node.setAttribute('role', 'status');
  node.textContent = `LEVEL UP! LVL ${level}`;
  document.body.appendChild(node);
  banner = node;
  if (motionAllowed()) {
    const rect = node.getBoundingClientRect();
    burst(rect.left + rect.width / 2, rect.top + rect.height, 'arcade');
  }
  setTimeout(() => {
    node.remove();
    if (banner === node) banner = null;
  }, 2200);
}
