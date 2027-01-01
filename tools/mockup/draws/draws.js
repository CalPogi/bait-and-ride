// The page. Prizes, prices, odds, pity and refunds are the ones in game/src/shared/Data/Draws.luau.
{
  const $ = (id) => document.getElementById(id), COMMON = ['Common', 'Uncommon'];
  const p = (icon, name, rarity, weight, stat, kind) => ({ icon, name, rarity, weight, stat, kind });
  const BANNERS = {
    spirits: { tab: 'Spirits', name: 'Spirits', line: 'Sea friends that follow you around. Each one has its own perk.', icon: 'spirit-coral-flame', c1: 25, c10: 225, prizes: [
      p('spirit-bubble-wisp', 'Bubble Wisp', 'Common', 16, '+5% luck', 1), p('spirit-driftwood-sprite', 'Driftwood Sprite', 'Common', 16, '+10% ramp coins', 1), p('spirit-foam-puff', 'Foam Puff', 'Common', 16, 'Tows 10% shorter', 1), p('spirit-pebble-pal', 'Pebble Pal', 'Common', 16, '+5% fish weight', 1),
      p('spirit-sand-swirl', 'Sand Swirl', 'Uncommon', 12, '+10% sell value', 1), p('spirit-coral-flame', 'Coral Flame', 'Uncommon', 12, '+10% tank income', 1), p('spirit-fog-ghostlight', 'Fog Ghostlight', 'Uncommon', 12, '10% free casts', 1)],
      // icon index, centre x, top, size, small plate?, plate y
      heroes: [[0, 700, 34, 148, 1], [3, 1424, 36, 148, 1], [1, 886, 30, 156, 1], [2, 1238, 30, 156, 1], [4, 780, 190, 208], [6, 1344, 190, 208], [5, 1062, 92, 306]] },
    rods: { tab: 'Rods', name: 'Limited Rods', line: 'You only get them from draws, and you keep them when you Rebirth.', only: 'Never sold in shops', icon: 'rod-galaxy', c1: 50, c10: 450, pity: 60, start: 41, prizes: [
      p('rod-galaxy', 'Galaxy Rod', 'Mythic', .5, '9 km · +30% luck · shiny', 1), p('rod-magma', 'Magma Rod', 'Legendary', 2.5, '7.5 km · +20% luck', 1), p('rod-sakura', 'Sakura Rod', 'Epic', 7, '6 km · +15% luck', 1), p('bait-golden-lure', 'Golden Lure ×3', 'Rare', 30, 'Best bait'), p('coins-pouch', '2M Coins', 'Common', 60, '')],
      heroes: [[2, 1390, 96, 262], [1, 716, 96, 262], [0, 1062, 24, 400]] },
    boards: { tab: 'Boards', name: 'Limited Boards', line: 'You only get them from draws, and you keep them when you Rebirth.', only: 'Never sold in shops', icon: 'ride-galaxy-board', c1: 50, c10: 450, pity: 60, start: 12, prizes: [
      p('ride-galaxy-board', 'Galaxy Board', 'Mythic', .5, '×3.25 ramp coins', 1), p('ride-rainbow-board', 'Rainbow Board', 'Legendary', 2.5, '×2.5 ramp coins', 1), p('ride-shark-board', 'Shark Board', 'Epic', 7, '×2 ramp coins', 1), p('boost-luck', '2× Luck 30 min', 'Rare', 30, 'Lasts 30 minutes'), p('coins-pouch', '2M Coins', 'Common', 60, '')],
      heroes: [[2, 1390, 96, 262], [1, 716, 96, 262], [0, 1062, 24, 400]] },
  };
  const REFUND = { Common: 10, Uncommon: 30, Epic: 20, Legendary: 60, Mythic: 150 };
  const calm = matchMedia('(prefers-reduced-motion: reduce)').matches, img = (n, c = '') => `<img ${c && `class="${c}"`} src="art/${n}.webp" alt="" draggable="false">`, still = new URLSearchParams(location.search).has('still');
  const stars = (r) => '<i></i>'.repeat(RANKS.indexOf(r) + 1), rank = (x) => RANKS.indexOf(x.rarity), pct = (x) => `${x.weight}%`;
  let id = 'rods', purse = 5000, busy = false; const owned = new Set(['spirit-bubble-wisp', 'rod-sakura']), pity = { rods: BANNERS.rods.start, boards: BANNERS.boards.start };
  const art = {}; for (const [k, n] of [['sky', 'bg-sky'], ['clam', 'pearl']]) { art[k] = new Image(); art[k].src = `art/${n}.webp`; }

  // ---------- the page ----------
  $('tabs').innerHTML = Object.entries(BANNERS).map(([k, b], i) => `<button role="tab" data-id="${k}" style="left:${i * 256}px;background-image:url(art/bg-${k}.webp)">${img(b.icon)}<span class="t">${b.tab}</span></button>`).join('');
  const plate = (x, y, z) => `<div class="plate" style="left:${z}px;top:${y}px;background:linear-gradient(${HUE[x.rarity]},${DEEP[x.rarity]} 70%)"><b>${x.name}</b><span><span class="stars" style="font-size:16px">${stars(x.rarity)}</span> ${x.stat}</span></div>`;
  function render() {
    const b = BANNERS[id]; document.querySelectorAll('#tabs button').forEach((t) => t.setAttribute('aria-selected', t.dataset.id === id));
    $('far').style.backgroundImage = `url(art/far-${id}.webp)`; $('bg').style.backgroundImage = `url(art/bg-${id}.webp)`;
    $('heroes').innerHTML = b.heroes.map(([i, x, y, s, small], n) => { const it = b.prizes[i], h = s * (id === 'spirits' ? 1 : .92); return `<div class="hero" data-deep="${s / 450}" style="left:${x - s / 2}px;top:${y}px;width:${s}px;height:${h}px"><div class="halo" style="background:radial-gradient(${rgba(HUE[it.rarity], .72)},${rgba(HUE[it.rarity], .25)} 38%,transparent 68%)"></div><div class="bob" style="animation-delay:${-n * 1.3}s">${img(it.icon, 'art')}</div></div>`; }).join('') + b.heroes.filter((h) => !h[4]).map(([i, x, y, s]) => plate(b.prizes[i], y + s * (id === 'spirits' ? .90 : .86), x)).join('');
    const left = b.pity - pity[id], n = b.prizes.filter((x) => owned.has(x.icon)).length, have = `<div id="pity"><b><em>You have ${n}</em> of 7</b><div class="track"><i style="width:${n / 7 * 100}%"></i></div><span>Equip them in the Bag.</span></div>`;
    $('words').innerHTML = `${b.only ? `<div class="only">${b.only}</div>` : '<div class="only">7 to collect</div>'}<h2 class="t">${b.name}</h2><p>${b.line}</p>` + (b.pity ? `<div id="pity"><b><em>Legendary or better</em> within ${left} draw${left === 1 ? '' : 's'}</b><div class="track"><i style="width:${Math.max(6, pity[id] / b.pity * 100)}%"></i></div><span>Sure at draw ${b.pity}. You are at ${pity[id]}.</span></div>` : have);
    const w = 1470 / b.prizes.length; $('odds').innerHTML = b.prizes.map((x, i) => `<div class="o" style="left:${6 + i * w}px;width:${w}px">${img(x.icon)}<b>${x.name}</b><span style="color:${HUE[x.rarity]}">${pct(x)}</span></div>`).join('');
    if (b.prizes.length > 5) document.querySelectorAll('#odds .o').forEach((o) => { o.children[1].style.fontSize = '17px'; o.children[0].style.cssText = 'width:66px;height:66px;top:20px'; o.children[1].style.left = o.children[2].style.left = '78px'; });
    for (const [el, n, c] of [['one', 1, b.c1], ['ten', 10, b.c10]]) { $(el).innerHTML = `<b class="t">Draw ×${n}</b><span class="cost t">${img('pearl')}<span>${c}</span></span>`; $(el).classList.toggle('poor', purse < c); }
    $('ten').dataset.save = `Save ${b.c1 * 10 - b.c10}`; $('pearls').textContent = purse.toLocaleString('en-US');
  }
  function note(text) { $('note').textContent = text; $('note').animate([{ opacity: 0, translate: '0 20px' }, { opacity: 1, translate: '0 0', offset: .12 }, { opacity: 1, offset: .8 }, { opacity: 0 }], 2200); }
  function pick(k) { if (k === id) return; id = k; render(); if (calm) return; $('scene').animate([{ opacity: .2, transform: 'scale(1.03)' }, { opacity: 1, transform: 'none' }], { duration: 320, easing: 'ease-out' }); document.querySelectorAll('.hero').forEach((h, i) => h.animate([{ transform: 'translateX(140px) scale(.8)', opacity: 0 }, { transform: 'none', opacity: 1 }], { duration: 480, delay: i * 45, fill: 'backwards', easing: 'cubic-bezier(.2,1.4,.4,1)' })); }
  function sheet() {
    const b = BANNERS[id], rows = b.prizes.map((x) => `<tr><td>${img(x.icon)}${x.name}</td><td><i style="background:${HUE[x.rarity]}"></i>${x.rarity}</td><td class="n">${x.kind ? `${REFUND[x.rarity]} pearls` : 'Stacks up'}</td><td class="n">${pct(x)}</td></tr>`).join('');
    $('sheet').innerHTML = `<div class="paper" role="dialog" aria-label="All odds"><h2>${b.name}: all odds</h2><table><tr><th>Prize</th><th>Rarity</th><th class="n">If you own it</th><th class="n">Chance each draw</th></tr>${rows}</table><p class="rule" style="top:${b.pity ? 428 : 540}px">${b.pity ? `<b style="position:static;color:#a05a00">Sure at draw ${b.pity}:</b> if ${b.pity - 1} draws in a row give no Legendary or Mythic, the next one is sure to: Legendary 83.3%, Mythic 16.7%. Getting one early starts the count again.<br><br>` : ''}A ×10 is ten single draws with these same chances.</p><button class="plank">Close</button></div>`;
    $('sheet').hidden = false; $('sheet').querySelector('button').onclick = () => { $('sheet').hidden = true; };
  }

  // ---------- drawing ----------
  function roll(b, sure) { const pool = sure ? b.prizes.filter(sure) : b.prizes, sum = pool.reduce((s, x) => s + x.weight, 0); let r = Math.random() * sum; for (const x of pool) if ((r -= x.weight) < 0) return x; return pool.at(-1); }
  function draw(count, best) {
    const b = BANNERS[id], cost = count === 10 ? b.c10 : b.c1; if (busy) return; if (!best && purse < cost) return note(`You need ${cost - purse} more pearls`);
    if (!best) purse -= cost; const got = [], at = Math.floor(Math.random() * count);
    for (let i = 0; i < count; i++) {
      let x; if (best) x = roll(b, i === at ? (q) => q.rarity === best : (q) => rank(q) < Math.max(1, RANKS.indexOf(best))); else { if (b.pity) pity[id]++; x = roll(b, b.pity && pity[id] >= b.pity ? (q) => rank(q) >= 4 : null); if (b.pity && rank(x) >= 4) pity[id] = 0; }
      const had = x.kind && owned.has(x.icon), back = had ? REFUND[x.rarity] : 0; if (x.kind) owned.add(x.icon); if (!best) purse += back; got.push({ ...x, isNew: x.kind && !had, back });
    }
    play(got, count);
  }
  let run = 0, onward = null;
  function play(got, count) {
    const me = ++run, best = RANKS[Math.max(...got.map(rank))], g = $('sky').getContext('2d'), end = pullLength(RANKS.indexOf(best)); busy = true; $('pull').hidden = false; $('show').innerHTML = ''; $('skip').hidden = false; onward = null;
    const reveal = () => { if (me !== run) return; run++; one(got, 0, count); };
    $('skip').onclick = () => { run++; count > 1 ? all(got, count) : one(got, 0, count); };
    if (calm) return reveal(); const t0 = performance.now();
    requestAnimationFrame(function tick(now) { if (me !== run || still) return; const t = Math.max(0, now - t0) / 1000; drawPull(g, art, Math.min(t, end), best, count); t >= end ? reveal() : requestAnimationFrame(tick); });
  }
  const under = (tint) => { const g = $('sky').getContext('2d'); g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; g.drawImage(art.sky, 0, 941 - 1881 + 60, 1672, 1881); return tint; };
  function one(got, i, count) {
    under(); const x = got[i], c = HUE[x.rarity], r = rank(x), last = i === got.length - 1, sub = x.back ? `You have it already: +${x.back} pearls` : [x.rarity, x.stat].filter(Boolean).join('  ·  ');
    $('show').innerHTML = `<div class="one"><div class="tint" style="background:radial-gradient(circle at 1150px 440px,${rgba(c, .85)},${rgba(DEEP[x.rarity], .55)} 38%,rgba(10,9,42,.55) 78%)"></div>${r >= 3 ? `<div class="rays" style="background:repeating-conic-gradient(${rgba(blend(c, '#ffffff', .5), .55)} 0 9deg,transparent 9deg 24deg);-webkit-mask:radial-gradient(circle,#000 10%,transparent 68%);mask:radial-gradient(circle,#000 10%,transparent 68%)"></div>` : ''}<div class="band"></div><div class="art">${img(x.icon)}</div>${x.isNew ? '<div class="new t">New!</div>' : ''}<div class="stars">${stars(x.rarity)}</div><h2 class="t" ${x.name.length > 12 ? 'style="font-size:80px;top:584px"' : ''}>${x.name}</h2><p>${sub}</p>${count > 1 ? `<div class="count t">${i + 1} of ${count}</div>` : ''}${count > 1 || !last ? '<div class="next t">Tap to go on</div>' : ''}</div>${count === 1 ? ends(1) : ''}`;
    $('skip').hidden = count === 1; $('skip').onclick = (e) => { e.stopPropagation(); all(got, count); };
    if (count === 1) { hook(1); document.querySelectorAll('.end').forEach((e) => { e.style.top = '800px'; e.style.left = e.classList.contains('ok') ? '960px' : '1290px'; }); }
    if (!calm && !still) { const q = (s) => $('show').querySelector(s), back = 'cubic-bezier(.2,1.7,.4,1)';
      q('.art').animate([{ transform: 'translateX(260px) scale(1.25)', filter: 'brightness(0)', opacity: 0 }, { transform: 'none', filter: 'brightness(0)', opacity: 1, offset: .38 }, { transform: 'none', filter: 'brightness(0)', offset: .55 }, { filter: 'brightness(2.6)', offset: .68 }, { filter: 'none' }], { duration: r >= 3 ? 1150 : 700, easing: 'ease-out' });
      const d = r >= 3 ? 700 : 400; q('.band').animate([{ transform: 'translateX(-1600px)' }, { transform: 'none' }], { duration: 300, delay: 100, fill: 'backwards', easing: 'ease-out' });
      for (const [s, k] of [['h2', 0], ['p', 90], ['.new', 420 + r * 70]]) q(s)?.animate([{ transform: s === '.new' ? 'scale(0)' : 'translateX(-160px)', opacity: 0 }, { transform: 'none', opacity: 1 }], { duration: 340, delay: d + k, fill: 'backwards', easing: back });
      document.querySelectorAll('.one .stars i').forEach((s, n) => s.animate([{ transform: 'scale(3)', opacity: 0 }, { transform: 'none', opacity: 1 }], { duration: 260, delay: d + 180 + n * 80, fill: 'backwards', easing: 'ease-in' })); }
    const since = performance.now(); onward = () => { if (count === 1 || (!still && performance.now() - since < 250)) return; last ? all(got, count) : one(got, i + 1, count); };
  }
  const ends = (n) => { const b = BANNERS[id]; return `<button class="draw end ok"><b class="t">OK</b></button><button class="draw end again"><b class="t">Again ×${n}</b><span class="cost t">${img('pearl')}<span>${n === 10 ? b.c10 : b.c1}</span></span></button>`; };
  function hook(n) { const shut = () => { run++; busy = false; $('pull').hidden = true; onward = null; render(); }; $('show').querySelector('.ok').onclick = shut; $('show').querySelector('.again').onclick = () => { shut(); draw(n); }; }
  function all(got, count) {
    under(); onward = null; $('skip').hidden = true; const row = [...got].sort((a, b) => rank(b) - rank(a) || b.isNew - a.isNew), w = 152;
    $('show').innerHTML = `<div class="all"><h2 class="t">You got</h2>${row.map((x, i) => { const c = HUE[x.rarity], big = rank(x) >= 3; return `<div class="card ${big ? 'hot' : ''}" style="left:${836 - w * 5 + 5 + i * w}px;background:${c};${big ? `box-shadow:0 0 46px 8px ${rgba(c, .85)};z-index:2` : ''}"><div class="in" style="background:linear-gradient(${rgba('#0f1140', .92)},${DEEP[x.rarity]} 46%,${c})">${img(x.icon, 'a')}</div><div class="stars">${stars(x.rarity)}</div><b>${x.name}</b><div class="got t" style="font-size:20px">${x.back ? img('pearl') + '+' + x.back : ''}</div>${x.isNew ? '<div class="n t">New!</div>' : ''}</div>`; }).join('')}</div>${ends(count)}`;
    hook(count); if (!calm && !still) document.querySelectorAll('.card').forEach((c, i) => c.animate([{ transform: 'translateY(-160px)', opacity: 0 }, { transform: 'none', opacity: 1 }], { duration: 380, delay: i * 55, fill: 'backwards', easing: 'cubic-bezier(.2,1.5,.4,1)' }));
  }

  // ---------- small things drifting over the banner ----------
  const MOTE = { spirits: ['#ffe6fb', '#d9b8ff', -1], rods: ['#fff3c4', '#a9d0ff', -.35], boards: ['#fff6cf', '#ffd08a', -.6] };
  const drift = (s) => { const g = $('motes').getContext('2d'), [a, b, v] = MOTE[id]; g.clearRect(0, 0, 776, 315); for (let i = 0; i < 34; i++) { const sp = .5 + rnd(i), y = ((rnd(i + 50) * 340 + v * s * 16 * sp) % 340 + 340) % 340 - 12, x = rnd(i + 9) * 776 + 14 * Math.sin(s * .7 * sp + i), r = 1.5 + 4 * rnd(i + 21), k = .35 + .6 * Math.abs(Math.sin(s * sp + i)); if (id === 'spirits' && i % 2) { g.strokeStyle = rgba(b, k); g.lineWidth = 1.3; g.beginPath(); g.arc(x, y, r, 0, 7); g.stroke(); } else glint(g, x, y, r * 1.5, .78 * (i % 2), rgba(i % 3 ? a : b, k)); } };
  const loop = (now) => { if (!busy) drift(now / 1000); if (!still && !calm) requestAnimationFrame(loop); };
  $('frame').addEventListener('pointermove', (e) => { if (calm) return; const r = $('frame').getBoundingClientRect(), x = (e.clientX - r.left) / r.width - .5, y = (e.clientY - r.top) / r.height - .5; document.querySelectorAll('.hero').forEach((h) => { h.style.translate = `${-x * 34 * h.dataset.deep}px ${-y * 20 * h.dataset.deep}px`; }); });

  $('tabs').onclick = (e) => { const b = e.target.closest('button'); if (b) pick(b.dataset.id); };
  $('one').onclick = () => draw(1); $('ten').onclick = () => draw(10); $('details').onclick = sheet; $('bag').onclick = () => note('Opens the Bag, where you equip prizes'); $('close').onclick = () => note('Closes the page in the game');
  $('show').onclick = (e) => { if (!e.target.closest('button')) onward?.(); };
  addEventListener('keydown', (e) => { if (e.key === 'Escape') $('sheet').hidden = true; if (onward && e.target.tagName !== 'BUTTON' && (e.key === ' ' || e.key === 'Enter')) { e.preventDefault(); onward(); } });
  document.querySelectorAll('#demo button').forEach((b) => { b.style.setProperty('--c', HUE[b.dataset.best]); b.onclick = () => { if (busy) return; if (b.dataset.best === 'Uncommon') pick('spirits'); else if (id === 'spirits') pick('rods'); draw(10, b.dataset.best); }; });
  const fit = () => { $('stage').style.transform = `scale(${$('frame').clientWidth / 1672})`; }; const size = new ResizeObserver(fit); size.observe($('frame')); fit(); render(); requestAnimationFrame(loop);
  window.__draws = { pick, one, all, BANNERS, at: (t, best, n) => { $('pull').hidden = false; $('show').innerHTML = ''; drawPull($('sky').getContext('2d'), art, t, best, n); }, art };
}
