const canvas = document.querySelector('canvas');
const ctx = canvas.getContext('2d', { alpha: false });
const wallpaper = new Image();
const logo = new Image();
wallpaper.src = '../assets/wallpaper.webp';
logo.src = '../assets/icon.svg';

const duration = 12;
const ink = '#30382c';
const mute = '#62705d';
const accent = '#b15534';
const monitor = { x: 113, y: 145, w: 839, h: 470, name: 'STUDIO DISPLAY' };
const laptop = { x: 986, y: 309, w: 501, h: 315, name: 'MACBOOK' };
const switches = [[1.49, 1], [3.86, 0], [5.7, 1], [7.76, 0]];
const stabilized = 8.35;
const sendAt = 9.47;

function rect(x, y, w, h, radius, fill, outline) {
  ctx.beginPath();
  ctx.roundRect(x, y, w, h, radius);
  if (fill) { ctx.fillStyle = fill; ctx.fill(); }
  if (outline) { ctx.strokeStyle = outline; ctx.lineWidth = 1; ctx.stroke(); }
}

function ellipse(x, y, rx, ry, fill) {
  ctx.beginPath();
  ctx.ellipse(x, y, rx, ry, 0, 0, 2 * Math.PI);
  ctx.fillStyle = fill;
  ctx.fill();
}

function line(points, color, width = 2) {
  ctx.beginPath();
  ctx.moveTo(...points[0]);
  points.slice(1).forEach(point => ctx.lineTo(...point));
  ctx.strokeStyle = color;
  ctx.lineWidth = width;
  ctx.lineJoin = ctx.lineCap = 'round';
  ctx.stroke();
}

function text(label, x, y, size, { color = ink, weight = 400, align = 'left', spacing = 0 } = {}) {
  ctx.textAlign = align;
  ctx.textBaseline = 'middle';
  ctx.font = `${weight} ${size}px "DM Sans"`;
  ctx.fillStyle = color;
  ctx.letterSpacing = `${spacing}px`;
  ctx.fillText(label, x, y);
  ctx.letterSpacing = '0px';
}

function gradient(x0, y0, x1, y1, ...colors) {
  const fill = ctx.createLinearGradient(x0, y0, x1, y1);
  colors.forEach((color, i) => fill.addColorStop(i / (colors.length - 1), color));
  return fill;
}

function shadow(x, y, w, h, radius, fill, amount = 0.22) {
  ctx.save();
  ctx.shadowColor = `rgba(43, 48, 36, ${amount})`;
  ctx.shadowBlur = 40;
  ctx.shadowOffsetY = 16;
  rect(x, y, w, h, radius, fill);
  ctx.restore();
}

function traffic(x, y) {
  ['#ea997f', '#e9c376', '#9db988'].forEach((color, i) => ellipse(x + i * 17, y, 5.5, 5.5, color));
}

function action(x, y, w, label, active = false) {
  rect(x, y, w, 34, 8, active ? '#405b38' : '#dfe9d8');
  text(label, x + w / 2, y + 17, 17, { color: active ? '#fff' : '#405b38', align: 'center', weight: 600 });
}

function board() {
  const x = 238, y = 207, w = 582, h = 405;
  shadow(x, y, w, h, 13, '#f8f9f3');
  rect(x, y, w, 43, [13, 13, 0, 0], '#ebeee5');
  traffic(x + 22, y + 21);
  text('Studio Notes', x + w / 2, y + 21, 16, { align: 'center', weight: 600 });
  rect(x, y + 43, 129, h - 43, [0, 0, 0, 13], '#eff2eb');
  text('WORKSPACE', x + 16, y + 75, 10, { color: mute, weight: 600, spacing: 1.5 });
  rect(x + 10, y + 93, 108, 32, 7, '#dde7d6');
  text('☷   Today', x + 18, y + 110, 14, { weight: 600 });
  text('○   Upcoming', x + 18, y + 150, 13, { color: mute });
  text('☆   Saved', x + 18, y + 181, 13, { color: mute });
  text('Weekend plans', x + 156, y + 86, 31, { weight: 600 });
  text('A few things to get out of the way.', x + 157, y + 115, 15, { color: mute });
  ['Pick a trail', 'Make a playlist', 'Pack the camera'].forEach((label, i) => {
    const row = y + 148 + i * 58;
    rect(x + 155, row, 400, 46, 9, '#fff', '#e0e6d9');
    rect(x + 170, row + 15, 16, 16, 4, i === 0 ? '#9eae92' : '#f4f7ef', '#c0cbbb');
    if (i === 0) line([[x + 173, row + 23], [x + 177, row + 27], [x + 183, row + 20]], '#fff', 1.6);
    text(label, x + 199, row + 24, 17);
    rect(x + 498, row + 18, 39, 9, 4, ['#dfebd9', '#f2e3cd', '#e9e0ed'][i]);
  });
  line([[x + 130, y + h - 54], [x + w, y + h - 54]], '#e1e6db', 1);
  action(474, 568, 119, '+ Add task');
}

function messages(t) {
  const x = 1041, y = 353, w = 394, h = 269;
  const sent = t >= sendAt && t < 11.35;
  shadow(x, y, w, h, 12, '#f8f9f4');
  rect(x, y, w, 40, [12, 12, 0, 0], '#edf0ea');
  traffic(x + 19, y + 20);
  ellipse(x + 154, y + 20, 12, 12, '#cbd9c6');
  text('S', x + 154, y + 20, 12, { align: 'center', weight: 600 });
  text('Sam', x + 175, y + 20, 16, { weight: 600 });
  text('Today 9:41 AM', x + w / 2, y + 59, 11, { color: mute, align: 'center' });
  rect(x + 17, y + 81, 170, 34, [12, 12, 12, 4], '#edf0e8');
  text('Still on for Saturday?', x + 28, y + 98, 15);
  if (sent) {
    rect(x + w - 165, y + 133, 148, 34, [12, 12, 4, 12], '#dcebd6');
    text('Absolutely!', x + w - 151, y + 150, 16);
    text('Delivered', x + w - 20, y + 183, 11, { color: mute, align: 'right' });
  }
  line([[x, y + h - 56], [x + w, y + h - 56]], '#e1e6db', 1);
  rect(x + 16, y + h - 45, w - 138, 34, 9, '#fff', '#d9e1d3');
  text(sent ? 'Message' : 'Absolutely!', x + 27, y + h - 28, 16, { color: sent ? mute : ink });
  action(x + w - 112, y + h - 45, 70, 'Send', !sent);
}

function appIcon(i, x, y, size) {
  const colors = [['#65bce4', '#277dbc'], ['#82d490', '#379758'], ['#718fde', '#5265ae'], ['#fbf4dc', '#e4d393'], ['#ed9978', '#cb6159'], ['#788781', '#43514c']];
  ctx.save();
  ctx.translate(x, y);
  ctx.scale(size / 42, size / 42);
  rect(0, 0, 42, 42, 10, gradient(0, 0, 35, 47, ...colors[i]));
  switch (i) {
    case 0:
      line([[8, 27], [17, 17], [24, 24], [34, 13]], '#f5fcff', 3);
      ellipse(13, 13, 3, 3, '#f5fcff');
      break;
    case 1:
      rect(8, 10, 26, 19, 7, '#f7fff7');
      line([[15, 26], [13, 32], [22, 27]], '#f7fff7', 2);
      break;
    case 2:
      rect(8, 12, 26, 19, 4, '#f8faff');
      line([[9, 14], [21, 23], [33, 14]], '#5c74c7', 1.5);
      break;
    case 3:
      [15, 21, 27].forEach((sy, j) => line([[11, sy], [j === 2 ? 24 : 31, sy]], '#a78c51', 1.6));
      break;
    case 4:
      line([[17, 28], [17, 14], [29, 11], [29, 25]], '#fff7f1', 2.6);
      ellipse(14, 28, 4, 3, '#fff7f1');
      ellipse(26, 25, 4, 3, '#fff7f1');
      break;
    case 5:
      line([[12, 15], [19, 21], [12, 27]], '#f4f8f2', 2.5);
      line([[23, 27], [31, 27]], '#f4f8f2', 2.5);
  }
  ctx.restore();
}

const clamp = t => Math.max(0, Math.min(1, t));
const ease = t => { const p = clamp(t); return p * p * (3 - 2 * p); };

function dockAmount(t, id) {
  let previous = 0;
  for (const [start, next] of switches) {
    if (t < start) break;
    if (t < start + 0.42) {
      return id === previous ? 1 - ease((t - start) / 0.16)
        : id === next ? ease((t - start - 0.15) / 0.27) : 0;
    }
    previous = next;
  }
  return +(id === previous);
}

function dock(screen, id, t) {
  const amount = dockAmount(t, id);
  if (!amount) return;
  const { x, y, w, h } = screen;
  const left = x + w / 2 - 162;
  const top = y + h - 67 + (1 - amount) * 76;
  shadow(left, top, 324, 59, 14, '#46504438');
  rect(left, top, 324, 59, 14, '#f4eee0f2', '#fff9');
  for (let i = 0; i < 6; i++) appIcon(i, left + 13 + i * 50, top + 7, 42);
  ellipse(left + 34, top + 53, 2, 2, '#606955');
  ellipse(left + 84, top + 53, 2, 2, '#606955');
}

function device(screen, id, t) {
  const { x, y, w, h, name } = screen;
  const bottom = y + h;
  if (id === 0) {
    rect(x + w / 2 - 48, bottom + 26, 96, 58, 5, gradient(x + w / 2 - 48, 0, x + w / 2 + 48, 0, '#a5a79a', '#d9d9d0', '#a9aea0'));
    rect(x + w / 2 - 91, bottom + 80, 182, 8, 6, '#9da398');
  }
  shadow(x - 11, y - 11, w + 22, h + (id ? 26 : 42), 17, '#2b3029');
  rect(x - 11, y - 11, w + 22, h + 22, 15, gradient(x, y, x + w, bottom, '#474940', '#222620', '#3d4138'));
  if (id === 0) {
    rect(x - 11, bottom, w + 22, 31, [0, 0, 13, 13], gradient(x, bottom, x + w, bottom + 42, '#b7bbaf', '#e2e3d8', '#adb1a5'));
  } else {
    rect(x - 35, bottom + 10, w + 70, 15, [3, 3, 12, 12], gradient(0, bottom + 10, 0, bottom + 26, '#dddcd4', '#a0a39a'));
    rect(x + w / 2 - 37, bottom + 10, 74, 4, [0, 0, 4, 4], '#a3a69c');
  }
  ctx.save();
  rect(x, y, w, h, 4);
  ctx.clip();
  const scale = Math.max(w / wallpaper.width, h / wallpaper.height);
  const ww = wallpaper.width * scale, wh = wallpaper.height * scale;
  ctx.drawImage(wallpaper, x + (w - ww) / 2, y + (h - wh) / 2, ww, wh);
  rect(x, y, w, 25, 0, '#faf0e1ae');
  text('◆', x + 15, y + 13, 11);
  text(id ? 'Messages' : 'Studio Notes', x + 34, y + 13, 12, { weight: 600 });
  text(id ? 'File   Edit' : 'File    Edit    View    Window', x + (id ? 102 : 115), y + 13, 11);
  text('Fri 9:41', x + w - 12, y + 13, 11, { align: 'right', weight: 600 });
  if (id) {
    rect(x + w / 2 - 37, y, 74, 12, [0, 0, 5, 5], '#272b25');
    messages(t);
  } else {
    board();
  }
  dock(screen, id, t);
  ctx.restore();
  text(name, x + 2, y - 29, 12, { weight: 600, color: mute, spacing: 2 });
}

const pointerStops = [
  [0, 1124, 528], [0.37, 1124, 528], [0.97, 1375, 586],
  [1.31, 1375, 622], [1.83, 1375, 622], [2.04, 1415, 565], [2.26, 1300, 550],
  [2.61, 1200, 490], [2.88, 1002, 470], [3.01, 925, 470], [3.45, 531, 583],
  [3.69, 531, 613], [4.15, 531, 613], [4.32, 488, 550], [4.52, 582, 527],
  [4.88, 942, 478], [5.02, 1003, 478], [5.34, 1371, 587], [5.53, 1371, 622],
  [6.01, 1371, 622], [6.24, 1315, 550], [6.43, 1363, 538], [6.67, 1407, 568],
  [6.99, 1011, 483], [7.12, 923, 483], [7.48, 531, 580], [7.61, 531, 613],
  [7.91, 531, 613], [8.18, 863, 477], [8.41, 1020, 477], [8.8, 1289, 503], [9.26, 1379, 622],
  [9.47, 1379, 592], [9.69, 1379, 592], [10.36, 1124, 528], [12, 1124, 528],
];

function cursor(t) {
  const next = pointerStops.findIndex(([time]) => time > t);
  const [start, sx, sy] = pointerStops[next - 1];
  const [end, ex, ey] = pointerStops[next];
  const p = ease((t - start) / (end - start));
  const x = sx + (ex - sx) * p, y = sy + (ey - sy) * p;
  if (x > monitor.x + monitor.w && x < laptop.x) return;
  const target = switches.find(([at]) => t >= at && t <= at + 0.36)?.[0]
    ?? (t >= sendAt && t <= sendAt + 0.45 ? sendAt : null);
  if (target !== null) {
    const step = clamp((t - target) / 0.42);
    ctx.save();
    ctx.globalAlpha = 1 - step;
    ctx.beginPath();
    ctx.arc(x, y, 10 + step * 26, 0, 2 * Math.PI);
    ctx.lineWidth = 4;
    ctx.strokeStyle = target === sendAt ? '#668a57' : '#e27749';
    ctx.stroke();
    ctx.restore();
  }
  ctx.save();
  ctx.translate(x, y);
  ctx.shadowColor = '#252a2266';
  ctx.shadowBlur = 6;
  ctx.shadowOffsetY = 3;
  ctx.beginPath();
  ctx.moveTo(0, 0);
  ctx.lineTo(9, 34);
  ctx.lineTo(15, 23);
  ctx.lineTo(27, 20);
  ctx.closePath();
  ctx.fillStyle = '#fff';
  ctx.fill();
  ctx.shadowColor = 'transparent';
  ctx.strokeStyle = '#222a22';
  ctx.lineWidth = 2.7;
  ctx.lineJoin = 'round';
  ctx.stroke();
  ctx.restore();
}

const captions = [
  [0, 'Just trying to hit Send.'],
  [1.49, 'And there goes the Dock.'],
  [3.86, 'Now it’s over here.'],
  [5.7, '…and back again.'],
  [stabilized, 'Give your Dock a home.'],
  [9.47, 'Message sent. Dock stays put.'],
  [11.35, 'Just trying to hit Send.'],
];

function render(time) {
  const t = ((time % duration) + duration) % duration;
  const calm = t >= stabilized && t < 11.35;
  ctx.fillStyle = gradient(0, 0, 1600, 800, '#e2e9dd', '#ecece1', '#f3e8de');
  ctx.fillRect(0, 0, 1600, 800);
  const glow = ctx.createRadialGradient(770, 642, 10, 770, 642, 630);
  glow.addColorStop(0, '#b2aa8b55');
  glow.addColorStop(1, '#b2aa8b00');
  ctx.fillStyle = glow;
  ctx.fillRect(0, 0, 1600, 800);
  text('THE MULTI-SCREEN SHUFFLE', 88, 68, 15, { weight: 600, spacing: 3, color: mute });
  const pill = calm ? '#dce7d5' : '#f4e3d5';
  const pillInk = calm ? '#48633e' : '#8f5237';
  rect(1264, 44, 248, 48, 24, pill);
  if (calm) {
    ctx.drawImage(logo, 1281, 54, 28, 28);
  } else {
    ellipse(1295, 68, 5, 5, accent);
  }
  text(calm ? 'WITH DOCKSTOP' : 'WITHOUT DOCKSTOP', 1321, 69, 15, { weight: 600, spacing: 1, color: pillInk });
  line([[88, 102], [1512, 102]], '#45513d22', 1);
  device(monitor, 0, t);
  device(laptop, 1, t);
  cursor(t);
  const caption = captions.findLastIndex(([time]) => time <= t);
  const [at, label] = captions[caption];
  const opacity = caption ? ease((t - at) / 0.22) : 1;
  const outgoing = opacity < 0.5;
  ctx.globalAlpha = Math.abs(2 * opacity - 1);
  text(outgoing ? captions[caption - 1][1] : label, 800, 744, 48, { weight: 600, align: 'center' });
  ctx.globalAlpha = 1;
}

window.heroReady = Promise.all([
  wallpaper.decode(), logo.decode(), document.fonts.load('400 16px "DM Sans"'), document.fonts.load('600 48px "DM Sans"'),
]).then(() => {
  if (new URLSearchParams(location.search).has('render')) {
    window.heroFrame = time => {
      render(time);
      return canvas.toDataURL('image/png').split(',')[1];
    };
    render(0);
  } else if (matchMedia('(prefers-reduced-motion: reduce)').matches) {
    render(2.1);
  } else {
    const start = performance.now();
    const tick = now => {
      render((now - start) / 1000);
      requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
  }
});
