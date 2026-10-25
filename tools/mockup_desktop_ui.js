const { t, tLeft, tMid, icon, pill, metric, hasAr } = require('./mockup_lib');

function dHead(pal, title, sub, opts = {}) {
  const { badge = null, badgeColor = pal.teal, badgeW = 120 } = opts;
  let s = t(746, 30, title, { size: 21, color: pal.text, weight: 880 });
  if (sub) s += t(746, 50, sub, { size: 9.8, color: pal.sub });
  if (badge) s += pill(0, 16, badgeW, 24, badge, pal, { bg: badgeColor + '1F', fg: badgeColor, size: 8.3 });
  return s;
}

function dCard(pal, x, y, w, h, title = null, sub = null) {
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="16" fill="${pal.card}" stroke="${pal.border}"/>`;
  if (title) s += t(x + w - 16, y + 26, title, { size: 10.5, color: pal.text, weight: 780 });
  if (sub) s += t(x + w - 16, y + 42, sub, { size: 8.2, color: pal.muted });
  return s;
}

function dKpi(pal, x, y, w, h, opt) {
  return metric(pal, x, y, w, h, opt);
}

function dTable(pal, x, y, w, headers, rows, widths, opts = {}) {
  const { rowH = 34, headerH = 32, title = null } = opts;
  const innerX = x + 16;
  const innerW = w - 32;
  const total = widths.reduce((a, b) => a + b, 0);
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${headerH + rows.length * rowH + 12}" rx="16" fill="${pal.card}" stroke="${pal.border}"/>`;
  if (title) {
    s += t(x + w - 16, y + 22, title, { size: 10.5, color: pal.text, weight: 780 });
    let cx = innerX + innerW;
    headers.forEach((h, i) => {
      const cw = (widths[i] / total) * innerW;
      s += t(cx - 6, y + 52, h, { size: 8.2, color: pal.muted, weight: 700 });
      cx -= cw;
    });
    const top = y + 60;
    rows.forEach((row, ri) => {
      const ry = top + ri * rowH;
      if (ri % 2 === 0) s += `<rect x="${innerX}" y="${ry}" width="${innerW}" height="${rowH}" rx="8" fill="${pal.card2}" opacity=".7"/>`;
      let rx = innerX + innerW;
      row.forEach((cell, ci) => {
        const cw = (widths[ci] / total) * innerW;
        const cellColor = ci === row.length - 1 ? pal.teal : (ci === 0 ? pal.text : pal.sub);
        s += t(rx - 6, ry + rowH / 2 + 3.4, String(cell), { size: ci === 0 ? 9.2 : 8.6, color: cellColor, weight: ci === 0 ? 700 : 500 });
        rx -= cw;
      });
      s += `<line x1="${innerX}" y1="${ry + rowH}" x2="${innerX + innerW}" y2="${ry + rowH}" stroke="${pal.border}" opacity=".55"/>`;
    });
    return s;
  }
  let cx = innerX + innerW;
  headers.forEach((h, i) => {
    const cw = (widths[i] / total) * innerW;
    s += t(cx - 6, y + 22, h, { size: 8.2, color: pal.muted, weight: 700 });
    cx -= cw;
  });
  rows.forEach((row, ri) => {
    const ry = y + 30 + ri * rowH;
    let rx = innerX + innerW;
    row.forEach((cell, ci) => {
      const cw = (widths[ci] / total) * innerW;
      s += t(rx - 6, ry + rowH / 2 + 3.4, String(cell), { size: ci === 0 ? 9 : 8.4, color: ci === 0 ? pal.text : pal.sub, weight: ci === 0 ? 700 : 500 });
      rx -= cw;
    });
  });
  return s;
}

function dChat(pal, x, y, w, lines, who) {
  const h = 26 + lines.length * 15;
  const fill = who === 'user' ? `url(#${pal.__def}-brand)` : pal.card;
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="14" fill="${fill}" stroke="${who === 'user' ? 'none' : pal.border}"/>`;
  lines.forEach((line, i) => {
    s += t(x + w - 14, y + 24 + i * 15, line, { size: i === 0 ? 9.6 : 8.8, color: who === 'user' ? '#FFFFFF' : (i === 0 ? pal.text : pal.sub), weight: i === 0 ? 700 : 500 });
  });
  return s;
}

function dNote(pal, x, y, w, text, opts = {}) {
  const { color = pal.teal, iconName = 'shield', h = 42 } = opts;
  let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="10" fill="${color}12" stroke="${color}33"/>`;
  s += icon(iconName, x + w - 24, y + h / 2 - 8, 15, color);
  s += t(x + w - 34, y + h / 2 + 3.4, text, { size: 8.4, color: pal.text, weight: 650 });
  return s;
}

module.exports = { dHead, dCard, dKpi, dTable, dChat, dNote };
