// The pull, drawn from its own clock: a star falls through the night, takes the colour of the best prize, lands in the sea,
// and a clam comes up and opens. pullLength(rank) is how long it runs; drawPull(ctx, art, t, best, count) draws moment t.
const RANKS = ['Common', 'Uncommon', 'Rare', 'Epic', 'Legendary', 'Mythic'];
const HUE = { Common: '#cfe3f5', Uncommon: '#8ff07a', Rare: '#5bbcff', Epic: '#c266ff', Legendary: '#ffc93a', Mythic: '#ff6fae' };
const DEEP = { Common: '#5d7389', Uncommon: '#2f8a45', Rare: '#1f6fc0', Epic: '#6a35c4', Legendary: '#d07c08', Mythic: '#cf2f7a' };
const FALL = 2.05, clampP = (x) => Math.max(0, Math.min(1, x)), smooth = (a, b, x) => { const t = clampP((x - a) / (b - a)); return t * t * (3 - 2 * t); }, lerp = (a, b, t) => a + (b - a) * t;
const rnd = (n) => { const s = Math.sin(n * 127.1 + 311.7) * 43758.5453; return s - Math.floor(s); };
const steps = (rank) => (rank >= 4 ? rank - 2 : 0); // Legendary and Mythic climb through Epic (and gold) before they open
const pullLength = (rank) => 3.35 + steps(rank) * .42;
const rgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16)), rgba = (h, a) => `rgba(${rgb(h).join()},${a})`;
const blend = (a, b, t) => { const p = rgb(a), q = rgb(b); return '#' + p.map((x, i) => Math.round(lerp(x, q[i], t)).toString(16).padStart(2, '0')).join(''); };
function spot(g, x, y, r, c, a) { if (r <= 0 || a <= 0) return; const d = g.createRadialGradient(x, y, 0, x, y, r); d.addColorStop(0, rgba('#ffffff', a)); d.addColorStop(.12, rgba(blend(c, '#ffffff', .55), a * .85)); d.addColorStop(.38, rgba(c, a * .34)); d.addColorStop(1, rgba(c, 0)); g.fillStyle = d; g.fillRect(x - r, y - r, r * 2, r * 2); }
function glint(g, x, y, r, turn, c) { g.save(); g.translate(x, y); g.rotate(turn); g.fillStyle = c; g.beginPath(); for (let i = 0; i < 8; i++) { const a = i / 8 * 6.283, q = i % 2 ? r * .2 : r; g.lineTo(Math.cos(a) * q, Math.sin(a) * q); } g.fill(); g.restore(); }
function drop(g, x, y, r, stretch, turn) { g.save(); g.translate(x, y); g.rotate(turn); g.beginPath(); g.ellipse(0, 0, r * stretch, r, 0, 0, 7); g.fillStyle = '#bfe6ff'; g.fill(); g.lineWidth = Math.max(1, r * .16); g.strokeStyle = '#3b6fc4'; g.stroke(); g.beginPath(); g.ellipse(-r * .2, -r * .3, r * .35, r * .22, 0, 0, 7); g.fillStyle = '#fff'; g.fill(); g.restore(); }
const SEA_Y = 700, LAND = 836;
// where the main star is at u (0 to 1) along its fall, in screen px while the camera tilts down
const path = (u) => { const k = Math.pow(u, 1.35); return [lerp(150, LAND, k) + 90 * Math.sin(u * 3.14), lerp(60, SEA_Y, Math.pow(u, 1.8))]; };
function drawPull(g, art, t, best, count) {
  const rank = RANKS.indexOf(best), end = pullLength(rank), hit = t - FALL, W = 1672, H = 941, pan = smooth(.55, FALL - .05, t), shake = hit > 0 ? 16 * Math.exp(-hit * 6) : 0;
  g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; g.globalCompositeOperation = 'source-over';
  const zoom = 1 + .05 * pan + .10 * smooth(FALL, end, t), ox = shake * Math.sin(t * 90), oy = shake * Math.cos(t * 77);
  g.translate(W / 2 + ox, SEA_Y + oy); g.scale(zoom, zoom); g.translate(-W / 2, -SEA_Y);
  const ih = W * 1800 / 1600; g.drawImage(art.sky, 0, lerp(0, H - ih + 60, pan), W, ih);
  // the colour: pale at first, the best prize's colour from two thirds down; big ones only show purple until the clam
  const seq = steps(rank) ? RANKS.slice(3, rank + 1) : [best], climb = clampP((t - FALL - .55) / (.42 * Math.max(1, seq.length - 1))) * (seq.length - 1), at = Math.min(seq.length - 1, Math.floor(climb + .15));
  const c = blend(HUE.Common, HUE[seq[at]], smooth(1.15, 1.35, t));
  if (hit < 0) {
    const u = clampP((t - .45) / (FALL - .45)); g.globalCompositeOperation = 'lighter';
    if (count > 1) for (let i = 0; i < 9; i++) { const v = clampP((t - .35 - i * .07) / 1.25), x0 = -100 + i * 200 + 60 * rnd(i), len = 170 + 90 * rnd(i + 4), x = x0 + v * 560, y = -80 + v * (700 + 200 * rnd(i + 9)), a = Math.sin(v * 3.14) * .75; const d = g.createLinearGradient(x, y, x - len * .62, y - len); d.addColorStop(0, rgba('#e8f3ff', a)); d.addColorStop(1, rgba('#7fb0ff', 0)); g.strokeStyle = d; g.lineWidth = 5; g.lineCap = 'round'; g.beginPath(); g.moveTo(x, y); g.lineTo(x - len * .62, y - len); g.stroke(); spot(g, x, y, 34, '#a9ccff', a); }
    if (u > 0) {
      const n = 60; for (let i = n; i >= 0; i--) { const q = u - i * .0058; if (q < 0) continue; const [x, y] = path(q), k = 1 - i / n, w = 17 * Math.pow(k, 1.3) * (1 + u * .6); spot(g, x, y, w * 4.2, c, .10 * k); g.fillStyle = rgba(blend(c, '#ffffff', k * .8), .22 * k); g.beginPath(); g.arc(x, y, w * .7, 0, 7); g.fill(); }
      const [x, y] = path(u); spot(g, x, y, 130 + 110 * u, c, .8); glint(g, x, y, 78 + 40 * u, t * 5, '#ffffff');
      for (let i = 0; i < 26; i++) { const born = i / 26, age = u - born; if (age < 0 || age > .34) continue; const [px, py] = path(born), a = 1 - age / .34; glint(g, px + (rnd(i) - .5) * 90 * (1 + age * 3) - age * 140, py + (rnd(i + 7) - .5) * 90 + age * 150, 13 * a + 3, i, rgba(blend(c, '#ffffff', .5), a)); }
      const turn = (t - 1.15) / .45; if (turn > 0 && turn < 1) { const [bx, by] = path(clampP((1.15 - .45) / (FALL - .45))); g.strokeStyle = rgba(c, (1 - turn) * .9); g.lineWidth = 12 * (1 - turn) + 1; g.beginPath(); g.arc(bx, by, 40 + 330 * smooth(0, 1, turn), 0, 7); g.stroke(); }
    }
  } else {
    // light standing on the water, rings running out, drops thrown up
    const open = smooth(0, .18, hit), beat = seq.length > 1 ? Math.exp(-((climb + .15) % 1) * 5) * (at > 0 ? 1 : 0) : 0, grow = smooth(FALL + .5, end, t);
    g.globalCompositeOperation = 'lighter'; const w = lerp(20, 210, open) * (1 + .7 * beat + .8 * grow);
    const col = g.createLinearGradient(LAND - w, 0, LAND + w, 0); col.addColorStop(0, rgba(c, 0)); col.addColorStop(.32, rgba(c, .42 * open)); col.addColorStop(.5, rgba(blend(c, '#ffffff', .75), .85 * open)); col.addColorStop(.68, rgba(c, .42 * open)); col.addColorStop(1, rgba(c, 0)); g.fillStyle = col; g.fillRect(LAND - w, -200, w * 2, SEA_Y + 200);
    g.save(); g.translate(LAND, SEA_Y); g.scale(1, .24); spot(g, 0, 0, 760 * open * (1 + .3 * grow), c, .8); for (let i = 0; i < 4; i++) { const q = (hit * .75 - i * .2) % 1.1; if (q <= 0) continue; g.strokeStyle = rgba(blend(c, '#ffffff', .55), .8 * (1 - q / 1.1)); g.lineWidth = 16 * (1 - q / 1.1) + 2; g.beginPath(); g.arc(0, 0, 80 + 700 * q, 0, 7); g.stroke(); } g.restore();
    if (grow > 0) { g.save(); g.translate(LAND, 470); g.rotate(t * .5); g.globalAlpha = Math.min(1, grow * 1.2 + beat * .3); for (let i = 0; i < 14; i++) { g.rotate(6.283 / 14); const d = g.createLinearGradient(0, 0, 900, 0); d.addColorStop(0, rgba(c, .6)); d.addColorStop(1, rgba(c, 0)); g.fillStyle = d; g.beginPath(); g.moveTo(0, 0); g.lineTo(900, -80); g.lineTo(900, 80); g.fill(); } g.restore(); }
    g.globalCompositeOperation = 'source-over';
    for (let i = 0; i < 70; i++) { const s = rnd(i + 2), a = -1.57 + (rnd(i) - .5) * 1.9, v = 520 + 720 * s, vx = Math.cos(a) * v * .75, vy = Math.sin(a) * v, y = vy * hit + 1050 * hit * hit; if (y > 30 && hit > .1) continue; drop(g, LAND + (rnd(i + 60) - .5) * 190 + vx * hit, SEA_Y + y, 3 + 10 * Math.pow(rnd(i + 30), 2) * (1 - .4 * clampP(hit)), 1.7, Math.atan2(vy + 2100 * hit, vx)); }
    const up = smooth(.18, .62, hit), over = 1 + .18 * Math.sin(clampP((hit - .18) / .5) * 3.14), sz = 330 * up * over * (1 + .10 * beat + .12 * grow), jig = Math.sin(t * 52) * (.02 + .05 * grow + .05 * beat);
    if (up > 0) { const y = lerp(SEA_Y + 30, 470, up); g.globalCompositeOperation = 'lighter'; spot(g, LAND, y, 430 + 190 * grow + 150 * beat, c, .75); g.globalCompositeOperation = 'source-over'; g.save(); g.translate(LAND, y); g.rotate(jig); g.drawImage(art.clam, -sz / 2, -sz / 2, sz, sz); g.restore(); g.globalCompositeOperation = 'lighter'; spot(g, LAND, y + sz * .06, (90 + 420 * grow * grow + 120 * beat), c, .55 + .45 * grow);
      for (let i = 0; i < 20; i++) { const q = (hit * .9 + rnd(i)) % 1, a = i * 2.4, r = lerp(430, 120, q); glint(g, LAND + Math.cos(a + t) * r, y + Math.sin(a + t) * r * .8, 17 * Math.sin(q * 3.14), t * 3 + i, rgba(blend(c, '#ffffff', .6), .95)); } }
  }
  g.globalCompositeOperation = 'source-over'; g.setTransform(1, 0, 0, 1, 0, 0);
  const white = Math.max(1 - smooth(0, .4, t), hit > 0 ? .75 * Math.exp(-hit * 13) : 0, smooth(end - .22, end, t)); if (white > .003) { g.fillStyle = rgba(t < .4 ? '#0a1040' : blend(c, '#ffffff', .85), white); g.fillRect(0, 0, W, H); }
}
if (typeof module !== 'undefined') module.exports = { pullLength, RANKS };
