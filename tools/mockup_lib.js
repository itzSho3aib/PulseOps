const fs = require('fs');
const path = require('path');

const OUT = path.join(__dirname, '..', 'design', 'mockups');
fs.mkdirSync(OUT, { recursive: true });

let uid = 0;
const nid = (p) => `${p}${++uid}`;
const esc = (s) => String(s)
  .replace(/&/g, '&amp;')
  .replace(/</g, '&lt;')
  .replace(/>/g, '&gt;')
  .replace(/"/g, '&quot;');
const hasAr = (s) => /[\u0600-\u06FF]/.test(String(s));

const P = {
  light: {
    bg: '#F4F9FF', bg2: '#EAF4FF', surface: '#FFFFFF', surface2: '#EDF6FF',
    card: '#FFFFFF', card2: '#F2F8FF', border: '#DCEAF8', border2: '#C8DDF2',
    text: '#071A33', sub: '#475569', muted: '#94A3B8', faint: '#F8FBFF',
    teal: '#0FB9A9', tealSoft: '#D6FBF5', blue: '#1677FF', blueSoft: '#E0EDFF',
    cyan: '#18D9FF', green: '#10B981', greenSoft: '#D1FAE5',
    amber: '#F59E0B', amberSoft: '#FEF3C7', red: '#EF4444', redSoft: '#FEE2E2',
    purple: '#8B5CF6', purpleSoft: '#EDE9FE', shadow: 'rgba(7,26,51,.10)',
    nav: '#FFFFFF', hero: '#071A33', heroText: '#F8FAFC', grid: 'rgba(22,119,255,.055)'
  },
  dark: {
    bg: '#06101F', bg2: '#071A33', surface: '#08182C', surface2: '#0C2340',
    card: '#0B1F3D', card2: '#102A52', border: 'rgba(24,217,255,.20)', border2: 'rgba(24,217,255,.30)',
    text: '#F8FAFC', sub: '#A8B8CC', muted: '#6F839B', faint: '#081426',
    teal: '#2EE6D2', tealSoft: 'rgba(25,215,197,.14)', blue: '#4D9CFF', blueSoft: 'rgba(22,119,255,.18)',
    cyan: '#18D9FF', green: '#34D399', greenSoft: 'rgba(16,185,129,.15)',
    amber: '#FBBF24', amberSoft: 'rgba(245,158,11,.16)', red: '#F87171', redSoft: 'rgba(239,68,68,.16)',
    purple: '#A78BFA', purpleSoft: 'rgba(139,92,246,.18)', shadow: 'rgba(0,0,0,.35)',
    nav: '#0A1B33', hero: '#0B1F3D', heroText: '#F8FAFC', grid: 'rgba(24,217,255,.055)'
  }
};

function defs(pal, id) {
  return `<defs>
    <linearGradient id="${id}-brand" x1="0" y1="0" x2="1" y2="1"><stop stop-color="${pal.blue}"/><stop offset=".55" stop-color="${pal.cyan}"/><stop offset="1" stop-color="${pal.teal}"/></linearGradient>
    <linearGradient id="${id}-hero" x1="0" y1="0" x2="1" y2="1"><stop stop-color="${pal.hero}"/><stop offset="1" stop-color="${pal.blue}" stop-opacity=".72"/></linearGradient>
    <linearGradient id="${id}-teal" x1="0" y1="0" x2="1" y2="1"><stop stop-color="${pal.teal}"/><stop offset="1" stop-color="${pal.cyan}"/></linearGradient>
    <filter id="${id}-shadow" x="-20%" y="-20%" width="140%" height="160%"><feDropShadow dx="0" dy="8" stdDeviation="10" flood-color="${pal.shadow}"/></filter>
  </defs>`;
}

function t(x, y, str, opt = {}) {
  const { size = 12, color = '#071A33', weight = 500, anchor = 'end', opacity = 1, letter = 0 } = opt;
  const ar = hasAr(str);
  let a = anchor;
  if (ar) {
    if (a === 'end') a = 'start';
    else if (a === 'start') a = 'end';
  }
  return `<text x="${x}" y="${y}" font-family="Segoe UI, Tahoma, Arial, sans-serif" font-size="${size}" font-weight="${weight}" fill="${color}" text-anchor="${a}"${ar ? ' direction="rtl"' : ''} opacity="${opacity}" letter-spacing="${letter}">${esc(str)}</text>`;
}
function tLeft(x, y, str, opt = {}) { return t(x, y, str, { ...opt, anchor: 'start' }); }
function tMid(x, y, str, opt = {}) { return t(x, y, str, { ...opt, anchor: 'middle' }); }

const ICONS = {
  home: 'M3 11l9-8 9 8v9a2 2 0 0 1-2 2h-4v-6H9v6H5a2 2 0 0 1-2-2z',
  users: 'M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2M13 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0M22 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75',
  user: 'M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2M16 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0',
  calendar: 'M8 2v4M16 2v4M3 10h18M5 4h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2z',
  message: 'M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z',
  list: 'M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01',
  building: 'M3 21h18M6 21V7l6-4 6 4v14M9 9h.01M9 13h.01M9 17h.01M15 9h.01M15 13h.01M15 17h.01',
  activity: 'M22 12h-4l-3 9L9 3l-3 9H2',
  shield: 'M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z',
  bot: 'M12 8V4M8 8h8a3 3 0 0 1 3 3v5a3 3 0 0 1-3 3H8a3 3 0 0 1-3-3v-5a3 3 0 0 1 3-3zM9 12h.01M15 12h.01M9 16h6',
  heart: 'M20.8 4.6a5.5 5.5 0 0 0-7.8 0L12 5.7l-1-1.1a5.5 5.5 0 0 0-7.8 7.8l1 1L12 21l7.8-7.6 1-1a5.5 5.5 0 0 0 0-7.8z',
  scan: 'M3 7V5a2 2 0 0 1 2-2h2M17 3h2a2 2 0 0 1 2 2v2M21 17v2a2 2 0 0 1-2 2h-2M7 21H5a2 2 0 0 1-2-2v-2M7 12h10',
  bell: 'M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9M10.3 21a2 2 0 0 0 3.4 0',
  settings: 'M12 15.5a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM19.4 15a1.7 1.7 0 0 0 .3 1.9l.1.1-1.9 1.9-.1-.1a1.7 1.7 0 0 0-1.9-.3 1.7 1.7 0 0 0-1 1.5v.2h-2.7v-.2a1.7 1.7 0 0 0-1-1.5 1.7 1.7 0 0 0-1.9.3l-.1.1L7 17l.1-.1a1.7 1.7 0 0 0 .3-1.9 1.7 1.7 0 0 0-1.5-1H5.7v-2.7h.2a1.7 1.7 0 0 0 1.5-1 1.7 1.7 0 0 0-.3-1.9L7 8.3l1.9-1.9.1.1a1.7 1.7 0 0 0 1.9.3 1.7 1.7 0 0 0 1-1.5v-.2H15v.2a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.9-.3l.1-.1 1.9 1.9-.1.1a1.7 1.7 0 0 0-.3 1.9 1.7 1.7 0 0 0 1.5 1h.2V14h-.2a1.7 1.7 0 0 0-1.5 1z',
  search: 'M11 19a8 8 0 1 0 0-16 8 8 0 0 0 0 16zM21 21l-4.3-4.3',
  qr: 'M3 3h6v6H3zM15 3h6v6h-6zM3 15h6v6H3zM15 15h2v2h-2zM19 15h2v2h-2zM15 19h2v2h-2zM19 19h2v2h-2z',
  clock: 'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20zM12 6v6l4 2',
  check: 'M20 6 9 17l-5-5',
  plus: 'M12 5v14M5 12h14',
  arrow: 'M5 12h14M13 6l6 6-6 6',
  back: 'M19 12H5M11 18l-6-6 6-6',
  filter: 'M3 5h18l-7 8v6l-4 2v-8z',
  refresh: 'M21 12a9 9 0 1 1-3-6.7M21 3v6h-6',
  lock: 'M6 11h12a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2v-7a2 2 0 0 1 2-2zM8 11V7a4 4 0 0 1 8 0v4',
  pin: 'M20 10c0 6-8 12-8 12S4 16 4 10a8 8 0 1 1 16 0zM12 13a3 3 0 1 0 0-6 3 3 0 0 0 0 6z',
  phone: 'M22 16.9v3a2 2 0 0 1-2.2 2 19.8 19.8 0 0 1-8.6-3.1 19.5 19.5 0 0 1-6-6A19.8 19.8 0 0 1 2 4.2 2 2 0 0 1 4 2h3a2 2 0 0 1 2 1.7c.1 1 .4 2 .7 2.9a2 2 0 0 1-.5 2.1L8 10a16 16 0 0 0 6 6l1.3-1.2a2 2 0 0 1 2.1-.5c.9.3 1.9.6 2.9.7a2 2 0 0 1 1.7 2z',
  wave: 'M2 12h3l2-7 3 14 2-9 2 5 2-3h4',
  alert: 'M12 9v4M12 17h.01M10.3 3.9 1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z'
};

function icon(name, x, y, s, color, opacity = 1, sw = 2) {
  const d = ICONS[name] || ICONS.activity;
  return `<g transform="translate(${x} ${y}) scale(${s / 24})" fill="none" stroke="${color}" stroke-width="${sw}" stroke-linecap="round" stroke-linejoin="round" opacity="${opacity}"><path d="${d}"/></g>`;
}

function card(pal, x, y, w, h, opt = {}) {
  const { fill = pal.card, border = pal.border, rx = 18, shadow = false, opacity = 1, sw = 1 } = opt;
  return `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${rx}" fill="${fill}" stroke="${border}" stroke-width="${sw}" opacity="${opacity}"${shadow ? ` filter="url(#${opt.def || ''}-shadow)"` : ''}/>`;
}
function pill(x, y, w, h, label, pal, opt = {}) {
  const { bg = pal.tealSoft, fg = pal.teal, size = 9.5, weight = 700, iconName = null, align = 'middle' } = opt;
  const ic = iconName ? icon(iconName, x + 8, y + h / 2 - 6, 12, fg) : '';
  const tx = iconName ? x + (w + 22) / 2 : x + w / 2;
  return `<g><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${h / 2}" fill="${bg}" stroke="${opt.border || 'none'}"/>${ic}${tMid(tx, y + h / 2 + 3.6, label, { size, color: fg, weight })}</g>`;
}
function btn(x, y, w, h, label, pal, opt = {}) {
  const { kind = 'primary', iconName = null, size = 11.5 } = opt;
  const fill = kind === 'primary' ? `url(#${opt.def}-brand)`
    : kind === 'ghost' ? 'transparent'
    : kind === 'glass' ? 'rgba(255,255,255,.20)'
    : kind === 'dark' ? '#FFFFFF'
    : pal.card2;
  const stroke = kind === 'ghost' ? pal.border2 : kind === 'glass' ? 'rgba(255,255,255,.45)' : 'none';
  const fg = kind === 'primary' ? '#FFFFFF'
    : kind === 'danger' ? pal.red
    : kind === 'glass' ? '#FFFFFF'
    : kind === 'dark' ? pal.hero
    : pal.text;
  const ic = iconName ? icon(iconName, x + 14, y + h / 2 - 7, 14, fg) : '';
  return `<g><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${h / 2}" fill="${fill}" stroke="${stroke}"/>${ic}${tMid(iconName ? x + (w + 18) / 2 : x + w / 2, y + h / 2 + 4, label, { size, color: fg, weight: 750 })}</g>`;
}
function metric(pal, x, y, w, h, opt) {
  const { label, value, sub = '', color = pal.teal, iconName = 'activity', size = 17 } = opt;
  return `<g>${card(pal, x, y, w, h, { fill: pal.card, border: pal.border })}
    <rect x="${x + 10}" y="${y + 12}" width="24" height="24" rx="8" fill="${color}22"/>
    ${icon(iconName, x + 16, y + 18, 12, color)}
    ${t(x + w - 12, y + 22, label, { size: 9, color: pal.sub, weight: 650 })}
    ${t(x + w - 12, y + h - 18, value, { size, color: pal.text, weight: 850 })}
    ${sub ? t(x + w - 12, y + h - 6, sub, { size: 8, color: pal.muted }) : ''}
  </g>`;
}
function bar(pal, x, y, w, h, pct, color) {
  return `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${h / 2}" fill="${pal.border}"/><rect x="${x}" y="${y}" width="${Math.max(4, w * pct)}" height="${h}" rx="${h / 2}" fill="${color}"/>`;
}
function spark(pal, x, y, w, h, vals, color) {
  const min = Math.min(...vals), max = Math.max(...vals);
  const pts = vals.map((v, i) => `${x + (i / (vals.length - 1)) * w},${y + h - ((v - min) / Math.max(1, max - min)) * h}`).join(' ');
  return `<g><polyline points="${pts}" fill="none" stroke="${color}" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>
    <polyline points="${pts} ${x + w},${y + h} ${x},${y + h}" fill="${color}" opacity=".08" stroke="none"/></g>`;
}
function qrDemo(pal, x, y, s, dark = false) {
  const fg = dark ? '#071A33' : pal.text;
  const seed = [1,0,1,1,0,1,0,0,1,1,0,1,0,1,1,0,1,0,1,1,0,0,1,1,0,1,0,1,1,0,1,0,1,1,0,0,1,0,1,1,0,1,1,0,0,1,0,1,1,0,1,0,1,1,0,0,1,1,0,1,0,1,1,0,1,0,1,1,0,0,1];
  let cells = '';
  const n = 11, c = s / n;
  for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) {
    const idx = (i * 7 + j * 11 + i * j) % seed.length;
    if (seed[idx]) cells += `<rect x="${x + i * c + 1}" y="${y + j * c + 1}" width="${c - 2}" height="${c - 2}" rx="1" fill="${fg}"/>`;
  }
  const finder = (fx, fy) => `<rect x="${fx}" y="${fy}" width="${c * 3}" height="${c * 3}" fill="${fg}"/><rect x="${fx + c * .55}" y="${fy + c * .55}" width="${c * 1.9}" height="${c * 1.9}" fill="${pal.surface}"/><rect x="${fx + c}" y="${fy + c}" width="${c}" height="${c}" fill="${fg}"/>`;
  return `<g><rect x="${x - 6}" y="${y - 6}" width="${s + 12}" height="${s + 12}" rx="10" fill="${pal.surface}" stroke="${pal.border}"/>${cells}${finder(x, y)}${finder(x + c * 8, y)}${finder(x, y + c * 8)}
    <rect x="${x + s / 2 - 15}" y="${y + s / 2 - 8}" width="30" height="16" rx="5" fill="${pal.hero}" opacity=".92"/>${tMid(x + s / 2, y + s / 2 + 3.5, 'DEMO', { size: 6.5, color: '#FFFFFF', weight: 800, letter: 0.6 })}</g>`;
}
function avatar(pal, x, y, s, label, color = pal.teal) {
  return `<g><circle cx="${x + s / 2}" cy="${y + s / 2}" r="${s / 2}" fill="${color}"/><text x="${x + s / 2}" y="${y + s / 2 + 4}" font-family="Segoe UI, Tahoma, sans-serif" font-size="${s * .36}" font-weight="800" fill="#FFFFFF" text-anchor="middle">${esc(label)}</text></g>`;
}
function topBar(pal, role, opt = {}) {
  const { dark = false, notif = 2 } = opt;
  return `<g>
    <rect x="0" y="28" width="360" height="48" fill="${pal.surface}" opacity=".92"/>
    <line x1="0" y1="76" x2="360" y2="76" stroke="${pal.border}"/>
    ${icon('bell', 20, 44, 17, pal.sub)}
    <circle cx="31" cy="43" r="5" fill="${pal.red}"/>${tMid(31, 45.2, String(notif), { size: 6.5, color: '#fff', weight: 800 })}
    ${icon('settings', 47, 44, 17, pal.sub)}
    ${icon('search', 74, 44, 17, pal.sub)}
    ${tMid(180, 52, 'Pulse', { size: 16, color: pal.text, weight: 850, letter: -0.4 })}${tMid(216, 52, 'Ops', { size: 16, color: pal.teal, weight: 850 })}
    <rect x="272" y="35" width="72" height="26" rx="13" fill="${pal.card2}" stroke="${pal.border}"/>
    <circle cx="287" cy="48" r="8" fill="${pal.teal}"/>${tMid(287, 51, hasAr(role) ? role.slice(0, 1) : role.slice(0, 1), { size: 8, color: '#fff', weight: 800 })}
    ${t(337, 51.5, role, { size: 8.5, color: pal.text, weight: 700 })}
  </g>`;
}
function bottomNav(pal, items, active, opt = {}) {
  const { dark = false } = opt;
  const w = 328, x = 16, y = 692, h = 54;
  const itemW = w / items.length;
  const parts = [];
  items.forEach((it, i) => {
    const cx = x + w - (i + .5) * itemW;
    const on = i === active;
    if (on) parts.push(`<rect x="${cx - 31}" y="${y + 6}" width="62" height="42" rx="16" fill="${pal.tealSoft}" stroke="${pal.border2}"/>`);
    parts.push(icon(it.icon, cx - 9, y + 12, 18, on ? pal.teal : pal.muted, on ? 1 : .8, on ? 2.2 : 1.8));
    parts.push(tMid(cx, y + 45, it.label, { size: 7.8, color: on ? pal.teal : pal.muted, weight: on ? 800 : 550 }));
  });
  return `<g><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${h / 2}" fill="${pal.nav}" stroke="${pal.border}"/>${parts.join('')}</g>`;
}

function phoneFrame(spec, pal, idx, theme, defId) {
  const { x, y, caption, role, body, nav, active = 0, auth = false } = spec;
  const w = 360, h = 760, clip = nid('clip');
  const captionSize = 13;
  return `<g>
    <text x="${x}" y="${y - 22}" font-family="Segoe UI, Tahoma, sans-serif" font-size="${captionSize}" font-weight="800" fill="${pal.text}" direction="rtl" text-anchor="end">${esc(caption)}</text>
    <circle cx="${x + 360}" cy="${y - 27}" r="4" fill="${pal.teal}"/>
    <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="34" fill="${pal.bg}" stroke="${pal.border2}" stroke-width="1.5" filter="url(#${defId}-shadow)"/>
    <g clip-path="url(#${clip})">
      <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="34" fill="${pal.bg}"/>
      <rect x="${x}" y="${y}" width="${w}" height="130" fill="${pal.bg2}" opacity=".85"/>
      <circle cx="${x + 330}" cy="${y + 10}" r="100" fill="${pal.blue}" opacity=".045"/>
      <!-- status bar -->
      ${tLeft(x + 18, y + 18, '9:41', { size: 9, color: pal.text, weight: 700 })}
      <rect x="${x + 306}" y="${y + 11}" width="16" height="7" rx="2" fill="${pal.text}" opacity=".8"/><rect x="${x + 325}" y="${y + 11}" width="16" height="7" rx="2" fill="${pal.text}" opacity=".55"/><rect x="${x + 346}" y="${y + 10}" width="4" height="9" rx="1.5" fill="${pal.text}" opacity=".6"/>
      <g transform="translate(${x} ${y})">
        ${auth ? '' : topBar(pal, role)}
        ${typeof body === 'function' ? body(pal, defId) : body}
        ${auth ? '' : bottomNav(pal, nav, active)}
      </g>
    </g>
    <clipPath id="${clip}"><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="34"/></clipPath>
  </g>`;
}

function mobileBoard({ file, title, subtitle, theme, frames, roleNote = '' }) {
  const pal = P[theme];
  const defId = nid('def');
  pal.__def = defId;
  const cols = frames.length > 4 ? 3 : 2;
  const rows = Math.ceil(frames.length / cols);
  const gapX = 38, gapY = 66, left = 48, top = 176;
  const width = left * 2 + cols * 360 + (cols - 1) * gapX;
  const height = top + rows * 760 + (rows - 1) * gapY + 92;
  const positions = frames.map((f, i) => ({ ...f, x: left + (i % cols) * (360 + gapX), y: top + Math.floor(i / cols) * (760 + gapY) }));
  const bg = theme === 'light'
    ? `<rect width="${width}" height="${height}" fill="#F4F9FF"/><rect width="${width}" height="150" fill="#EAF4FF"/><circle cx="${width - 90}" cy="35" r="150" fill="#18D9FF" opacity=".08"/><circle cx="120" cy="120" r="190" fill="#1677FF" opacity=".05"/>`
    : `<rect width="${width}" height="${height}" fill="#06101F"/><rect width="${width}" height="150" fill="#071A33"/><circle cx="${width - 90}" cy="35" r="150" fill="#18D9FF" opacity=".07"/><circle cx="120" cy="120" r="190" fill="#1677FF" opacity=".09"/>`;
  let grid = '';
  for (let gx = 0; gx < width; gx += 32) for (let gy = 0; gy < height; gy += 32) grid += `<circle cx="${gx}" cy="${gy}" r=".8" fill="${pal.grid}"/>`;
  const body = positions.map((f, i) => phoneFrame(f, pal, i, theme, defId)).join('');
  const content = `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}">
    ${defs(pal, defId)}${bg}${grid}
    <g>
      ${tLeft(left, 38, 'PULSEOPS • VECTOR UI SYSTEM 2026', { size: 10, color: pal.teal, weight: 800, letter: 1.8 })}
      ${tLeft(left, 82, subtitle, { size: 12, color: pal.sub, weight: 500 })}
      ${t(width - 48, 58, title, { size: 32, color: pal.text, weight: 900 })}
      ${pill(width - 188, 78, 140, 26, theme === 'light' ? 'MOBILE • LIGHT' : 'MOBILE • DARK', pal, { bg: theme === 'light' ? pal.blueSoft : 'rgba(24,217,255,.12)', fg: pal.blue, size: 8.5, letter: .7 })}
      ${roleNote ? `<rect x="${left}" y="108" width="${width - left * 2}" height="26" rx="9" fill="${pal.card}" stroke="${pal.border}"/>${icon('shield', left + 12, 114, 13, pal.teal)}${t(width - left - 12, 124.5, roleNote, { size: 9.5, color: pal.sub, weight: 600 })}` : ''}
    </g>
    ${body}
    <text x="${left}" y="${height - 26}" font-family="Segoe UI, Tahoma, sans-serif" font-size="9" fill="${pal.muted}" letter-spacing=".5">PulseOps design reference • Runtime UI uses live API data only • Phone frames are 360 × 760</text>
    <text x="${width - left}" y="${height - 26}" font-family="Segoe UI, Tahoma, sans-serif" font-size="9" fill="${pal.muted}" text-anchor="end" direction="rtl">مرجع تصميم — الواجهة الفعلية تعتمد على بيانات الخادم فقط</text>
  </svg>`;
  fs.writeFileSync(path.join(OUT, file), content);
  console.log('wrote', file, `${width}x${height}`);
}

function desktopBoard({ file, title, subtitle, theme, screens, roleNote = '' }) {
  const pal = P[theme];
  const defId = nid('def');
  pal.__def = defId;
  const cols = screens.length > 1 ? 2 : 1;
  const rows = Math.ceil(screens.length / cols);
  const w = 980, h = 620, gapX = 42, gapY = 58, left = 48, top = 168;
  const width = left * 2 + cols * w + (cols - 1) * gapX;
  const height = top + rows * h + (rows - 1) * gapY + 82;
  const bg = theme === 'light'
    ? `<rect width="${width}" height="${height}" fill="#F4F9FF"/><circle cx="${width - 100}" cy="20" r="170" fill="#18D9FF" opacity=".07"/>`
    : `<rect width="${width}" height="${height}" fill="#06101F"/><circle cx="${width - 100}" cy="20" r="170" fill="#18D9FF" opacity=".08"/>`;
  let grid = '';
  for (let gx = 0; gx < width; gx += 34) for (let gy = 0; gy < height; gy += 34) grid += `<circle cx="${gx}" cy="${gy}" r=".8" fill="${pal.grid}"/>`;
  const frames = screens.map((s, i) => desktopFrame({ ...s, x: left + (i % cols) * (w + gapX), y: top + Math.floor(i / cols) * (h + gapY) }, pal, defId));
  const content = `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}">
    ${defs(pal, defId)}${bg}${grid}
    ${tLeft(left, 38, 'PULSEOPS • VECTOR UI SYSTEM 2026', { size: 10, color: pal.teal, weight: 800, letter: 1.8 })}
    ${tLeft(left, 82, subtitle, { size: 12, color: pal.sub })}
    ${t(width - 48, 58, title, { size: 32, color: pal.text, weight: 900 })}
    ${pill(width - 194, 78, 146, 26, theme === 'light' ? 'DESKTOP • LIGHT' : 'DESKTOP • DARK', pal, { bg: theme === 'light' ? pal.blueSoft : 'rgba(24,217,255,.12)', fg: pal.blue, size: 8.5, letter: .7 })}
    ${roleNote ? `<rect x="${left}" y="108" width="${width - left * 2}" height="26" rx="9" fill="${pal.card}" stroke="${pal.border}"/>${icon('shield', left + 12, 114, 13, pal.teal)}${t(width - left - 12, 124.5, roleNote, { size: 9.5, color: pal.sub, weight: 600 })}` : ''}
    ${frames.join('')}
    <text x="${left}" y="${height - 24}" font-family="Segoe UI, Tahoma, sans-serif" font-size="9" fill="${pal.muted}">PulseOps design reference • Desktop breakpoint ≥ 1200 px • Live API data only</text>
    <text x="${width - left}" y="${height - 24}" font-family="Segoe UI, Tahoma, sans-serif" font-size="9" fill="${pal.muted}" text-anchor="end" direction="rtl">مرجع تصميم — سطح المكتب — بيانات الخادم فقط</text>
  </svg>`;
  fs.writeFileSync(path.join(OUT, file), content);
  console.log('wrote', file, `${width}x${height}`);
}

function desktopFrame(spec, pal, defId) {
  const { x, y, caption, role, navActive = 0, nav = [], body } = spec;
  const w = 980, h = 620, clip = nid('clip');
  const sidebar = 210, top = 64;
  const itemH = 42;
  const navSvg = nav.map((it, i) => {
    const yy = 154 + i * itemH;
    const on = i === navActive;
    return `${on ? `<rect x="14" y="${yy - 14}" width="182" height="34" rx="10" fill="${pal.tealSoft}" stroke="${pal.border2}"/>` : ''}
      ${icon(it.icon, 28, yy - 8, 15, on ? pal.teal : pal.muted)}
      ${t(190, yy + 3, it.label, { size: 10, color: on ? pal.teal : pal.sub, weight: on ? 750 : 550 })}`;
  }).join('');
  const content = `<g>
    <text x="${x}" y="${y - 20}" font-family="Segoe UI, Tahoma, sans-serif" font-size="13" font-weight="800" fill="${pal.text}" text-anchor="end" direction="rtl">${esc(caption)}</text>
    <circle cx="${x + 980}" cy="${y - 25}" r="4" fill="${pal.teal}"/>
    <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="20" fill="${pal.bg}" stroke="${pal.border2}" stroke-width="1.5" filter="url(#${defId}-shadow)"/>
    <g clip-path="url(#${clip})">
      <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="20" fill="${pal.bg}"/>
      <rect x="${x}" y="${y}" width="${sidebar}" height="${h}" fill="${pal.surface}" stroke="${pal.border}"/>
      ${tMid(x + 105, y + 38, 'Pulse', { size: 17, color: pal.text, weight: 850 })}${tLeft(x + 147, y + 38, 'Ops', { size: 17, color: pal.teal, weight: 850 })}
      ${tMid(x + 105, y + 55, role, { size: 8, color: pal.muted, weight: 650, letter: .4 })}
      <line x1="${x + 14}" y1="${y + 74}" x2="${x + 196}" y2="${y + 74}" stroke="${pal.border}"/>
      <g transform="translate(${x} ${y})">${navSvg}</g>
      <rect x="${x + 14}" y="${y + h - 64}" width="182" height="48" rx="12" fill="${pal.card2}" stroke="${pal.border}"/>
      <circle cx="${x + 36}" cy="${y + h - 40}" r="12" fill="${pal.teal}"/>
      ${tMid(x + 36, y + h - 36, role.slice(0, 1), { size: 10, color: '#fff', weight: 800 })}
      ${t(x + 184, y + h - 44, role, { size: 9.5, color: pal.text, weight: 750 })}
      ${t(x + 184, y + h - 30, 'Live session • API', { size: 7.5, color: pal.muted })}
      <rect x="${x + sidebar}" y="${y}" width="${w - sidebar}" height="${top}" fill="${pal.surface}" opacity=".92"/>
      <line x1="${x + sidebar}" y1="${y + top}" x2="${x + w}" y2="${y + top}" stroke="${pal.border}"/>
      ${icon('search', x + sidebar + 24, y + 24, 17, pal.muted)}
      ${tLeft(x + sidebar + 50, y + 36, 'بحث سريع في مساحة العمل...', { size: 9.5, color: pal.muted })}
      ${icon('bell', x + w - 94, y + 24, 17, pal.sub)}
      ${icon('settings', x + w - 62, y + 24, 17, pal.sub)}
      <rect x="${x + w - 46}" y="${y + 18}" width="28" height="28" rx="9" fill="${pal.card2}" stroke="${pal.border}"/>
      <circle cx="${x + w - 32}" cy="${y + 32}" r="8" fill="${pal.teal}"/>
      <g transform="translate(${x + sidebar} ${y + top})">${typeof body === 'function' ? body(pal, defId) : body}</g>
    </g>
    <clipPath id="${clip}"><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="20"/></clipPath>
  </g>`;
  return content;
}

module.exports = { P, t, tLeft, tMid, icon, card, pill, btn, metric, bar, spark, qrDemo, avatar, mobileBoard, desktopBoard, phoneFrame, desktopFrame, OUT, defs, nid, esc, hasAr };

if (require.main === module) {
  require('./generate_mockup_boards');
}
