import http from 'node:http';
import { readFile, stat } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const siteRoot = fileURLToPath(new URL('../', import.meta.url));
const root = path.resolve(siteRoot, process.argv[2] || '.');
const port = Number(process.env.PORT || 3000);
const types = { '.html': 'text/html; charset=utf-8', '.css': 'text/css; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.svg': 'image/svg+xml', '.webp': 'image/webp', '.jpg': 'image/jpeg', '.ttf': 'font/ttf', '.txt': 'text/plain; charset=utf-8', '.xml': 'application/xml' };
const publicFiles = new Set(['index.html', 'support/index.html', 'privacy/index.html', 'styles.css', 'app.js', 'robots.txt', 'sitemap.xml', 'llms.txt', 'llms-full.txt']);
http.createServer(async (req, res) => {
  try {
    const pathname = decodeURIComponent(new URL(req.url, 'http://localhost').pathname);
    const route = pathname.match(/^\/(guides\/[a-z0-9-]+|support|privacy)\/?$/);
    const filename = path.resolve(root, `.${route ? `/${route[1]}/index.html` : pathname === '/' ? '/index.html' : pathname}`);
    const relative = path.relative(root, filename);
    const isGuide = /^guides\/[a-z0-9-]+\/index\.html$/.test(relative.split(path.sep).join('/'));
    const isPublicAsset = relative.startsWith(`assets${path.sep}`) && ['.svg', '.webp', '.jpg', '.ttf', '.txt'].includes(path.extname(relative));
    if ((!publicFiles.has(relative) && !isPublicAsset && !isGuide) || relative.startsWith('..') || path.isAbsolute(relative) || /(^|\/)\./.test(relative) || !['GET', 'HEAD'].includes(req.method)) {
      res.writeHead(403).end('Forbidden');
      return;
    }
    if (!(await stat(filename)).isFile()) throw new Error('Not a file');
    const body = await readFile(filename);
    res.writeHead(200, { 'Content-Type': types[path.extname(filename)] || 'application/octet-stream', 'X-Content-Type-Options': 'nosniff', 'Cache-Control': 'no-cache' });
    res.end(req.method === 'HEAD' ? undefined : body);
  } catch {
    res.writeHead(404).end('Not found');
  }
}).listen(port, '0.0.0.0', () => console.log(`DockStop site: http://localhost:${port}`));
