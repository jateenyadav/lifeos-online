// Copies the shared Gym data (docs/GYM.md §2) into the phone app and the website.
import { copyFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const files = ['exercises.json', 'foods-in.json'];
for (const target of ['apps/mobile/assets/gym', 'apps/web/public/gym']) {
  mkdirSync(join(root, target), { recursive: true });
  for (const file of files)
    copyFileSync(join(root, 'shared/gym', file), join(root, target, file));
  console.log(`Copied ${files.length} files to ${target}`);
}
