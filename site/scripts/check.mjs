import { readFile, access } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const root = fileURLToPath(new URL('../', import.meta.url));
const html = await readFile(path.join(root, 'index.html'), 'utf8');
const css = await readFile(path.join(root, 'styles.css'), 'utf8');
const ids = new Set([...html.matchAll(/\bid="([^"]+)"/g)].map((match) => match[1]));
let checked = 0;
for (const [, reference] of html.matchAll(/(?:src|href)="([^"]+)"/g)) {
  if (/^https?:/.test(reference) || reference === '#') continue;
  if (reference.startsWith('#')) {
    if (!ids.has(reference.slice(1))) throw new Error(`Broken anchor: ${reference}`);
  } else {
    await access(path.join(root, reference));
  }
  checked++;
}
for (const [, asset] of css.matchAll(/url\(['"]?([^'")]+)['"]?\)/g)) {
  await access(path.join(root, asset));
  checked++;
}
console.log(`Checked ${checked} local asset references and anchors.`);
