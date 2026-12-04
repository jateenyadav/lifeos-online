// Needs playwright-core: run with CHROME=<path to Chrome> node shared/brand/export-icons.mjs (writes ./out).
import { chromium } from 'playwright-core';
import { readFileSync, mkdirSync } from 'node:fs';
import { dirname } from 'node:path';
const svg = readFileSync(new URL('./lifeos-icon.svg', import.meta.url), 'utf8');
// Monochrome (themed icons): every mark white, no glow, no outline.
const mono = svg
  .replace(/url\(#lime\)|url\(#hot\)|#D4FF00/g, '#ffffff')
  .replace(/ filter="url\(#glow\)"/g, '')
  .replace(/ stroke="#0B0B0B" stroke-width="\d+"/g, '');
const b = await chromium.launch({ executablePath: process.env.CHROME });
const p = await b.newPage();
async function shot(out, size, { css = '', src = svg, round = 0 } = {}) {
  mkdirSync(dirname(out), { recursive: true });
  await p.setViewportSize({ width: size, height: size });
  await p.setContent(`<html><head><style>body{margin:0;background:transparent}${css}</style></head><body><div style="width:${size}px;height:${size}px;overflow:hidden;border-radius:${round}%">${src.replace('<svg ', `<svg width="${size}" height="${size}" `)}</div></body></html>`);
  await p.screenshot({ path: out, omitBackground: true });
}
const R = 'out/android/res';
const dens = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };
for (const [d, s] of Object.entries(dens)) {
  await shot(`${R}/mipmap-${d}/ic_launcher.png`, 48 * s, { round: 22 });
  await shot(`${R}/mipmap-${d}/ic_launcher_round.png`, 48 * s, { round: 50 });
  await shot(`${R}/mipmap-${d}/ic_launcher_foreground.png`, 108 * s, { css: '#bgl{display:none} #fg{transform:scale(.667);transform-origin:512px 512px}' });
  await shot(`${R}/mipmap-${d}/ic_launcher_background.png`, 108 * s, { css: '#fg{display:none}' });
  await shot(`${R}/mipmap-${d}/ic_launcher_monochrome.png`, 108 * s, { css: '#bgl{display:none} #fg{transform:scale(.667);transform-origin:512px 512px}', src: mono });
}
await shot('out/play_store_512.png', 512);
const ios = JSON.parse(readFileSync(new URL('../../apps/mobile/ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json', import.meta.url), 'utf8'));
for (const img of ios.images) {
  const px = Math.round(parseFloat(img.size) * parseInt(img.scale));
  await shot(`out/ios/${img.filename}`, px);
}
await b.close();
console.log('done');
