import { cp, mkdir, rm } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const root = fileURLToPath(new URL('../', import.meta.url));
const output = path.join(root, 'dist');
await rm(output, { recursive: true, force: true });
await mkdir(output, { recursive: true });
for (const file of ['index.html', 'styles.css', 'app.js', 'robots.txt', 'sitemap.xml', 'llms.txt', 'llms-full.txt']) {
  await cp(path.join(root, file), path.join(output, file));
}
for (const directory of ['guides', 'support', 'privacy']) {
  await cp(path.join(root, directory), path.join(output, directory), { recursive: true });
}
await cp(path.join(root, 'assets'), path.join(output, 'assets'), {
  recursive: true,
  filter: (source) => !source.endsWith('wallpaper-original.png'),
});
console.log('Built static DockStop site in site/dist. No dependencies or external runtime services.');
