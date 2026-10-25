const lib = require('./mockup_lib');
const { t, tLeft, tMid, icon, card, pill, btn, hasAr } = lib;

const chipW = (label, size = 9.5) =>
  Math.round(String(label).length * (hasAr(label) ? 6.3 : 5.6) + 22);

function head(pal, title, sub, opts = {}) {
  const { badge = null, badgeColor = pal.teal, badgeW = 118 } = opts;
  let s = t(344, 106, title, { size: 19, weight: 850, color: pal.text });
  if (sub) s += t(344, 124, sub, { size: 9.5, color: pal.sub });
  if (badge) s += pill(16, 90, badgeW, 22, badge, pal, { bg: badgeColor + '1F', fg: badgeColor, size: 8.5 });
  return s;
}

function sectionLabel(pal, y, label, action = null) {
  let s = t(344, y, label, { size: 10.5, color: pal.sub, weight: 750 });
  if (action) s += tLeft(16, y, action, { size: 9, color: pal.teal, weight: 700 });
  return s;
}

function chip(pal, x, y, w, label, active, h = 26) {
  const bg = active ? `url(#${pal.__def}-brand)` : pal.card;
  const fg = active ? '#FFFFFF' : pal.sub;
  return `<g><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${h / 2}" fill="${bg}" stroke="${active ? 'none' : pal.border}"/>${tMid(x + w / 2, y + h / 2 + 3.4, label, { size: 8.8, color: fg, weight: active ? 800 : 600 })}</g>`;
}

function chipRow(pal, right, y, labels, activeIndex = 0, minX = 16, h = 26) {
  let cursor = right;
  const parts = [];
  labels.forEach((label, i) => {
    const w = chipW(label);
    if (cursor - w < minX) return;
    parts.push(chip(pal, cursor - w, y, w, label, i === activeIndex, h));
    cursor -= w + 7;
  });
  return parts.join('');
}

function fieldBox(pal, x, y, w, h, label, iconName, placeholder, opts = {}) {
  const { value = null, valueColor = pal.text } = opts;
  let s = label ? t(x + w, y - 7, label, { size: 9.5, color: pal.sub, weight: 650 }) : '';
  s += `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="12" fill="${pal.card}" stroke="${pal.border}"/>`;
  s += iconName ? icon(iconName, x + 13, y + h / 2 - 8, 16, pal.muted) : '';
  s += t(x + w - 14, y + h / 2 + 3.6, value || placeholder, { size: 10, color: value ? valueColor : pal.muted, weight: value ? 650 : 500 });
  return s;
}

function infoRow(pal, x, y, w, label, value, opts = {}) {
  const { iconName = null, valueColor = pal.text, h = 34 } = opts;
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="10" fill="${pal.card2}" stroke="${pal.border}"/>`;
  if (iconName) s += icon(iconName, x + 10, y + h / 2 - 7, 14, pal.teal);
  s += t(x + w - 12, y + h / 2 + 3.4, label, { size: 9, color: pal.sub, weight: 600 });
  s += tLeft(x + (iconName ? 30 : 12), y + h / 2 + 3.6, value, { size: 10, color: valueColor, weight: 750 });
  return s;
}

function personRow(pal, x, y, w, h, opts) {
  const { name, sub = '', pillLabel = null, pillColor = pal.teal, actionLabel = null, avatarColor = pal.teal } = opts;
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="16" fill="${pal.card}" stroke="${pal.border}"/>`;
  s += `<circle cx="${x + w - 30}" cy="${y + h / 2}" r="17" fill="${avatarColor}"/>`;
  s += tMid(x + w - 30, y + h / 2 + 5, name.replace('Dr. ', '').slice(0, 1), { size: 13, color: '#FFFFFF', weight: 800 });
  s += t(x + w - 56, y + 26, name, { size: 11.5, color: pal.text, weight: 750 });
  if (sub) s += t(x + w - 56, y + 42, sub, { size: 8.6, color: pal.sub });
  if (pillLabel) s += pill(x + 12, y + h - 30, Math.min(112, chipW(pillLabel, 8)), 20, pillLabel, pal, { bg: pillColor + '1F', fg: pillColor, size: 8 });
  if (actionLabel) s += btn(x + 12, y + h / 2 - 16, 78, 32, actionLabel, pal, { kind: 'ghost', size: 9.5, def: pal.__def });
  return s;
}

function doctorCard(pal, x, y, w, h, opts) {
  const { name, specialty, hospital, actionLabel = 'حجز' } = opts;
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="18" fill="${pal.card}" stroke="${pal.border}"/>`;
  s += `<circle cx="${x + w - 32}" cy="${y + 34}" r="19" fill="url(#${pal.__def}-teal)"/>`;
  s += tMid(x + w - 32, y + 39, name.replace('Dr. ', '').slice(0, 1), { size: 14, color: '#FFFFFF', weight: 800 });
  s += t(x + w - 60, y + 30, name, { size: 11.8, color: pal.text, weight: 780 });
  s += t(x + w - 60, y + 46, specialty, { size: 8.8, color: pal.teal, weight: 650 });
  s += t(x + w - 60, y + 62, hospital, { size: 8.4, color: pal.sub });
  s += btn(x + 12, y + h - 40, 80, 30, actionLabel, pal, { kind: 'primary', size: 9.5, def: pal.__def });
  return s;
}

function appointmentRow(pal, x, y, w, h, opts) {
  const { time, title, meta, status, statusColor = pal.teal, actionLabel = null } = opts;
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="16" fill="${pal.card}" stroke="${pal.border}"/>`;
  s += `<rect x="${x + w - 62}" y="${y + 14}" width="50" height="46" rx="12" fill="${pal.card2}" stroke="${pal.border}"/>`;
  s += tMid(x + w - 37, y + 33, time, { size: 10.5, color: pal.text, weight: 800 });
  s += tMid(x + w - 37, y + 48, 'اليوم', { size: 7.5, color: pal.muted });
  s += t(x + w - 74, y + 26, title, { size: 11, color: pal.text, weight: 740 });
  if (meta) s += t(x + w - 74, y + 43, meta, { size: 8.6, color: pal.sub });
  if (status) s += pill(x + 12, y + 14, Math.min(110, chipW(status, 8)), 20, status, pal, { bg: statusColor + '1F', fg: statusColor, size: 8 });
  if (actionLabel) s += btn(x + 12, y + h - 40, 84, 28, actionLabel, pal, { kind: 'ghost', size: 9, def: pal.__def });
  return s;
}

function chatBubble(pal, x, y, w, lines, who = 'assistant', opts = {}) {
  const { tail = true } = opts;
  const h = 26 + lines.length * 16;
  const fill = who === 'user' ? `url(#${pal.__def}-brand)` : pal.card;
  const color = who === 'user' ? '#FFFFFF' : pal.text;
  const stroke = who === 'user' ? 'none' : pal.border;
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="16" fill="${fill}" stroke="${stroke}"/>`;
  lines.forEach((line, i) => {
    const lineColor = who === 'user' ? '#FFFFFF' : (i === 0 ? pal.text : pal.sub);
    s += t(x + w - 14, y + 26 + i * 16, line, { size: i === 0 ? 10 : 9.2, color: lineColor, weight: i === 0 ? 700 : 500 });
  });
  if (tail) s += `<path d="M ${x + 18} ${y + h - 2} l -8 10 l 14 -10 z" fill="${fill}"/>`;
  return s;
}

function stepHeader(pal, y, active = 1) {
  const w = 328, x = 16, half = w / 2;
  let s = `<rect x="${x}" y="${y}" width="${w}" height="44" rx="14" fill="${pal.card}" stroke="${pal.border}"/>`;
  s += `<rect x="${x + (active === 1 ? half : 0)}" y="${y + 4}" width="${half - 4}" height="36" rx="11" fill="url(#${pal.__def}-brand)"/>`;
  const items = [['1', 'اختيار الموعد'], ['2', 'المراجعة والتأكيد']];
  items.forEach(([n, label], i) => {
    const cx = x + half * (i + .5) + (i === 0 ? -2 : 2);
    const on = (i === 0 && active === 1) || (i === 1 && active === 2);
    s += `<circle cx="${cx - 34}" cy="${y + 22}" r="10" fill="${on ? 'rgba(255,255,255,.22)' : pal.card2}"/>`;
    s += tMid(cx - 34, y + 25.7, n, { size: 9.5, color: on ? '#FFFFFF' : pal.muted, weight: 800 });
    s += tMid(cx + 12, y + 25.5, label, { size: 8.6, color: on ? '#FFFFFF' : pal.sub, weight: on ? 750 : 550 });
  });
  return s;
}

function closeX(x, y, color) {
  return `<g stroke="${color}" stroke-width="2" stroke-linecap="round"><line x1="${x - 7}" y1="${y - 7}" x2="${x + 7}" y2="${y + 7}"/><line x1="${x + 7}" y1="${y - 7}" x2="${x - 7}" y2="${y + 7}"/></g>`;
}

function scopeNote(pal, x, y, w, text, opts = {}) {
  const { color = pal.teal, iconName = 'shield', h = 48 } = opts;
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="12" fill="${color}12" stroke="${color}33"/>`;
  s += icon(iconName, x + w - 26, y + h / 2 - 8, 16, color);
  s += t(x + w - 38, y + h / 2 + 3.6, text, { size: 8.8, color: pal.text, weight: 650 });
  return s;
}

function trustNote(pal, y, text) {
  return `<g>${icon('lock', 26, y - 8, 13, pal.muted)}${tMid(196, y + 2, text, { size: 8.2, color: pal.muted, weight: 550 })}</g>`;
}

function demoPill(pal, x, y, label = 'نموذج تصميم — قيم توضيحية') {
  return pill(x, y, 190, 20, label, pal, { bg: pal.amberSoft, fg: pal.amber, size: 7.5 });
}

module.exports = {
  chipW, head, sectionLabel, chip, chipRow, fieldBox, infoRow, personRow,
  doctorCard, appointmentRow, chatBubble, stepHeader, closeX, scopeNote, trustNote, demoPill
};
