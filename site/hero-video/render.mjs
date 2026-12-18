import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const output = name => fileURLToPath(new URL(name, import.meta.url));
const fps = 24;
const frames = 12 * fps;
const profile = await mkdtemp(join(tmpdir(), 'dockstop-chrome-'));
const chrome = spawn(process.env.CHROME_BIN || 'google-chrome', [
  '--headless', '--allow-file-access-from-files', '--remote-debugging-pipe',
  `--user-data-dir=${profile}`, '--no-first-run', '--disable-background-networking',
], { stdio: ['ignore', 'ignore', 'ignore', 'pipe', 'pipe'] });
const pending = new Map();
const events = new Map();
let sequence = 0;
let remainder = '';

chrome.stdio[4].setEncoding('utf8').on('data', chunk => {
  const packets = (remainder + chunk).split('\0');
  remainder = packets.pop();
  for (const packet of packets) {
    const message = JSON.parse(packet);
    if (message.id) {
      const { resolve, reject } = pending.get(message.id);
      pending.delete(message.id);
      if (message.error) reject(new Error(message.error.message));
      else resolve(message.result);
    } else if (events.has(message.method)) {
      events.get(message.method).resolve();
      events.delete(message.method);
    }
  }
});
function abort(error) {
  for (const task of [...pending.values(), ...events.values()]) task.reject(error);
}
chrome.on('error', abort);
chrome.on('exit', code => abort(new Error(`Chrome exited (${code})`)));
chrome.stdio[3].on('error', abort);

function send(method, params = {}, sessionId) {
  const id = ++sequence;
  return new Promise((resolve, reject) => {
    pending.set(id, { resolve, reject });
    chrome.stdio[3].write(JSON.stringify({ id, method, params, sessionId }) + '\0');
  });
}

function encoder(name, args) {
  const child = spawn('ffmpeg', [
    '-hide_banner', '-loglevel', 'error', '-y', '-f', 'image2pipe', '-framerate', String(fps),
    '-threads', '2', '-c:v', 'png', '-i', 'pipe:0', '-an', '-pix_fmt', 'yuv420p',
    '-threads', '4', ...args, output(name),
  ], { stdio: ['pipe', 'ignore', 'inherit'] });
  const done = once(child, 'exit').then(([code]) => {
    if (code !== 0) throw new Error(`ffmpeg failed writing ${name} (${code})`);
  });
  // The write callback also reports pipe errors; keep early exits from becoming unhandled rejections.
  done.catch(() => {});
  child.stdin.on('error', () => {});
  return { child, done };
}

const encoders = [];
const watchdog = setTimeout(() => {
  if (chrome.pid) chrome.kill('SIGKILL');
  for (const { child } of encoders) child.kill('SIGKILL');
  abort(new Error('Render timed out'));
}, 240_000);

try {
  const { targetId } = await send('Target.createTarget', { url: 'about:blank' });
  const { sessionId } = await send('Target.attachToTarget', { targetId, flatten: true });
  await send('Page.enable', {}, sessionId);
  const loaded = new Promise((resolve, reject) => events.set('Page.loadEventFired', { resolve, reject }));
  await send('Page.navigate', { url: new URL('scene.html?render', import.meta.url).href }, sessionId);
  await loaded;
  async function evaluate(expression) {
    const { result, exceptionDetails } = await send('Runtime.evaluate', {
      expression, awaitPromise: true, returnByValue: true,
    }, sessionId);
    if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text);
    return result.value;
  }
  await evaluate('window.heroReady.then(() => true)');
  const frame = async time => Buffer.from(await evaluate(`window.heroFrame(${time})`), 'base64');
  if (process.argv[2] === '--still') {
    const time = Number(process.argv[3]);
    if (!Number.isFinite(time) || !process.argv[4]) throw new Error('Usage: node render.mjs --still <seconds> <output.png>');
    await writeFile(process.argv[4], await frame(time));
  } else {
    encoders.push(
      encoder('hero.mp4', ['-c:v', 'libx264', '-preset', 'fast', '-crf', '19', '-movflags', '+faststart']),
      encoder('hero.webm', ['-c:v', 'libvpx-vp9', '-row-mt', '1', '-deadline', 'good', '-cpu-used', '4', '-b:v', '0', '-crf', '28']),
    );
    for (let i = 0; i < frames; i++) {
      const png = await frame(i / fps);
      if (i === 51) {
        const poster = spawn('ffmpeg', [
          '-hide_banner', '-loglevel', 'error', '-y', '-f', 'image2pipe', '-i', 'pipe:0',
          '-frames:v', '1', '-c:v', 'libwebp', '-quality', '90', output('hero-poster.webp'),
        ], { stdio: ['pipe', 'ignore', 'inherit'] });
        poster.stdin.end(png);
        const [code] = await once(poster, 'exit');
        if (code !== 0) throw new Error(`ffmpeg failed writing the poster (${code})`);
      }
      await Promise.all(encoders.map(({ child }) => new Promise((resolve, reject) => {
        child.stdin.write(png, error => error ? reject(error) : resolve());
      })));
    }
    for (const { child } of encoders) child.stdin.end();
    await Promise.all(encoders.map(({ done }) => done));
    console.log(`Rendered ${frames} frames at ${fps} fps: hero.mp4, hero.webm, hero-poster.webp.`);
  }
} finally {
  clearTimeout(watchdog);
  for (const { child } of encoders) if (child.exitCode === null) child.kill();
  if (chrome.pid && chrome.exitCode === null && chrome.signalCode === null) {
    chrome.kill();
    await once(chrome, 'exit');
  }
  await rm(profile, { recursive: true, force: true, maxRetries: 3, retryDelay: 100 });
}
