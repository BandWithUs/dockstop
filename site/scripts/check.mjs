import { readFile, readdir, stat } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const root = fileURLToPath(new URL('../', import.meta.url));
const origin = 'https://dockstop.app';
const read = (file) => readFile(path.join(root, file), 'utf8');
const directories = await readdir(path.join(root, 'guides'), { withFileTypes: true });
const informationRoutes = ['/support/', '/privacy/'];
const routes = ['/', ...informationRoutes, ...directories.filter((entry) => entry.isDirectory()).map((entry) => '/guides/' + entry.name + '/')];
const pages = new Map(await Promise.all(routes.map(async (route) => {
  const html = await read(route.slice(1) + 'index.html');
  const ids = new Set([...html.matchAll(/\sid\s*=\s*(["'])(.*?)\1/g)].map(([, , id]) => id));
  return [route, { html, ids }];
})));
const [css, sitemap, robots, llms, full] = await Promise.all(
  ['styles.css', 'sitemap.xml', 'robots.txt', 'llms.txt', 'llms-full.txt'].map(read),
);
const locations = [...sitemap.matchAll(/<loc>\s*(.*?)\s*<\/loc>/g)].map(([, url]) => url);
const canonicalUrls = routes.map((route) => origin + route);
if (locations.length !== canonicalUrls.length || !canonicalUrls.every((url) => locations.includes(url))) {
  throw new Error('sitemap.xml must list each page canonical exactly once.');
}
if (!/^User-agent: \*\s*\nAllow: \/\s*$/m.test(robots) || !robots.split(/\r?\n/).includes('Sitemap: ' + origin + '/sitemap.xml')) {
  throw new Error('robots.txt must allow crawlers and point to the canonical sitemap.');
}
const markdownLinks = (content) => new Set([...content.matchAll(/\]\((https:\/\/[^)\s]+)\)/g)].map(([, url]) => url));
for (const [file, content, required] of [
  ['llms.txt', llms, [...canonicalUrls, origin + '/llms-full.txt', 'https://github.com/BandWithUs/dockstop']],
  ['llms-full.txt', full, canonicalUrls],
]) {
  const links = markdownLinks(content);
  for (const url of required) {
    if (!links.has(url)) throw new Error(file + ' is missing a link to ' + url);
  }
}

let checked = 0;
let structuredData = 0;
async function checkReference(route, reference) {
  const url = new URL(reference, origin + route);
  if (url.origin !== origin || reference === '#') return;
  const pathname = decodeURIComponent(url.pathname);
  const pageRoute = pathname.replace(/\/index\.html$/, '/');
  const page = pages.get(pageRoute) ?? pages.get(pageRoute + '/');
  if (page) {
    if (url.hash && !page.ids.has(decodeURIComponent(url.hash.slice(1)))) {
      throw new Error(route + ': Broken anchor: ' + reference);
    }
  } else {
    const filename = path.resolve(root, '.' + pathname);
    const relative = path.relative(root, filename);
    if (relative.startsWith('..') || path.isAbsolute(relative) ||
        !(await stat(filename).catch(() => null))?.isFile()) {
      throw new Error(route + ': Missing local file: ' + reference);
    }
  }
  checked++;
}
for (const [route, { html }] of pages) {
  const footer = html.match(/<footer\b[^>]*>([\s\S]*?)<\/footer>/i)?.[1] ?? '';
  const footerLinks = new Set([...footer.matchAll(/\shref\s*=\s*(["'])(.*?)\1/g)].map(([, , href]) => href));
  for (const href of informationRoutes) {
    if (!footerLinks.has(href)) throw new Error(route + ': Missing footer link to ' + href);
  }
  const links = [...html.matchAll(/<link\b[^>]*>/gi)].map(([tag]) =>
    Object.fromEntries([...tag.matchAll(/\s([\w-]+)\s*=\s*(["'])(.*?)\2/g)].map(([, key, , value]) => [key, value])),
  );
  const canonicals = links.filter((link) => link.rel === 'canonical');
  if (canonicals.length !== 1 || canonicals[0].href !== origin + route) {
    throw new Error(route + ': Expected one matching canonical URL.');
  }
  if (!links.some((link) => link.rel === 'alternate' && link.type === 'text/plain' && link.href === '/llms.txt')) {
    throw new Error(route + ': Missing llms.txt alternate link.');
  }
  const blocks = [...html.matchAll(/<script\b[^>]*\stype\s*=\s*(["'])application\/ld\+json\1[^>]*>([\s\S]*?)<\/script>/gi)];
  if (!blocks.length) throw new Error(route + ': Missing JSON-LD.');
  for (const [, , block] of blocks) {
    try {
      JSON.parse(block);
    } catch (error) {
      throw new Error(route + ': Invalid JSON-LD: ' + error.message);
    }
    structuredData++;
  }
  for (const [, , reference] of html.matchAll(/\s(?:src|href)\s*=\s*(["'])(.*?)\1/g)) {
    await checkReference(route, reference);
  }
}
for (const [, asset] of css.matchAll(/url\(['"]?([^'")]+)['"]?\)/g)) {
  await checkReference('/styles.css', asset);
}
console.log('Checked ' + pages.size + ' HTML pages, ' + checked + ' local references and anchors, and ' + structuredData + ' JSON-LD blocks.');
console.log('Verified canonical URLs, sitemap.xml, robots.txt, llms.txt, and llms-full.txt.');
