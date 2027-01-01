// Screen, fingers and loop. Reads the finger, steps the rules (rules.js), has the sea drawn (stage.js)
// and puts the few things on the screen.
(() => {
  const $ = (id) => document.getElementById(id);
  const STEP = 1 / 120;
  // show name, name on screen, rarity, odds out of 100
  const FISH = [['clownfish', 'Clownfish', 'Common', 45], ['blue-tang', 'Blue Tang', 'Uncommon', 30], ['orca', 'Orca', 'Epic', 15], ['golden-turtle', 'Golden Turtle', 'Legendary', 10]];
  const LOST = { snap: 'The line snapped', away: 'It got away', hearts: 'It shook you off' };
  const HEART = 'M20 35C8 27 3 20 3 13C3 7 7 3 12 3C16 3 19 6 20 9C21 6 24 3 28 3C33 3 37 7 37 13C37 20 32 27 20 35Z';

  let game, fish, renderer, cam, ratio, coins = 0;
  let card = true, paused = false, ready = false, acc = 0, last = 0, slowFor = 0, slowSum = 0, slowN = 0;
  let seenPhase = 'idle', seenEvents = 0, seenHearts = 3;
  // what the screen is showing; all its clocks run on game time so a test can step them
  const fx = { clock: 0, bar: 0, barV: 0, after: null, hearts: null, plus: null, run: false, jump: 0 };

  // ---------- fingers and keys ----------
  const downs = new Map(); // id -> { side, hold, steer }, newest last
  let latch = false, tap = 0; // a press shorter than a step still counts once
  const dragging = () => game.phase === 'yank' || game.phase === 'drag';
  const holding = () => [...downs.values()].some((d) => d.hold);
  function put(id, side, hold, steer) {
    downs.delete(id); downs.set(id, { side, hold, steer });
    if (hold) latch = true;
    if (steer && side) tap = side;
  }
  const lift = (id) => downs.delete(id);
  const clear = () => { downs.clear(); latch = false; tap = 0; };
  // a finger on the glass: only one that lands during the drag may steer
  const finger = (id, x) => { if (ready && !card) put(id, x < $('app').clientWidth / 2 ? -1 : 1, true, dragging()); };
  // fingers still down when a catch is over do nothing until lifted
  const spend = () => { for (const d of downs.values()) d.hold = d.steer = false; latch = false; tap = 0; };
  const sideNow = () => { let s = 0; for (const d of downs.values()) if (d.steer && d.side) s = d.side; return s; };

  // ---------- rules ----------
  function pickFish() {
    let n = Math.random() * 100;
    fish = FISH.find((f) => (n -= f[3]) < 0) || FISH[0];
    game.show = fish[0];
  }
  function newGame(streak) {
    game = new Game({ seed: 1 + Math.floor(Math.random() * 1e9), streak });
    pickFish(); clear(); acc = 0;
    seenPhase = game.phase; seenEvents = 0; seenHearts = game.hearts;
    Object.assign(fx, { bar: 0, after: null, hearts: null, plus: null });
  }
  function watch() {
    const p = game.phase;
    if (p !== seenPhase) {
      if (seenPhase === 'power') fx.after = { t: 0, gold: !!game.perfect, v: game.power };
      if (p === 'idle') { pickFish(); spend(); fx.hearts = fx.plus = null; seenHearts = game.hearts; }
      seenPhase = p;
    }
    if (game.hearts < seenHearts) fx.hearts = { t: 0, left: game.hearts };
    seenHearts = game.hearts;
    for (; seenEvents < game.events.length; seenEvents++) {
      const n = game.events[seenEvents].name === 'coin' ? 1 : 0;
      if (!n) continue;
      coins += n;
      if (fx.plus && fx.plus.t < .35) { fx.plus.n += n; fx.plus.t = 0; } else fx.plus = { t: 0, n };
    }
  }
  function advance() {
    const input = card ? { hold: false, side: 0, tap: 0 } : { hold: latch || holding(), side: sideNow(), tap };
    latch = false; tap = 0;
    game.step(STEP, input);
    watch();
  }

  // ---------- the screen ----------
  const show = (id, on) => { const e = $(id); if (e.hidden === !!on) e.hidden = !on; return e; };
  const text = (id, s) => { const e = $(id); if (e.textContent !== s) e.textContent = s; };
  const clamp01 = (x) => Math.max(0, Math.min(1, x));
  // the player's head in screen pixels
  function head() {
    const h = typeof headAt === 'function' && headAt(cam), a = $('app');
    return { x: (h ? h.x : .5) * a.clientWidth, y: (h ? h.y : .55) * a.clientHeight, w: a.clientWidth, h: a.clientHeight };
  }
  function drawBar(dt) {
    const p = game.phase, bar = $('bar');
    let on = false, v = 0, alpha = 0, power = false, flash = false, shake = 0, red = 0;
    if (p === 'power') { on = power = true; v = clamp01(game.power); alpha = 1; fx.after = null; fx.bar = 0; }
    else if (p === 'reel' && game.line < .999 && (fx.wear = game.line < (fx.lineWas ?? 1) - 1e-5 ? 0 : (fx.wear ?? 9) + dt) < (game.line < 1 / 3 ? 3 : 1.2)) { on = true; v = fx.barV = clamp01(game.line); alpha = fx.bar = Math.min(1, fx.bar + dt * 10); red = clamp01((1 - v) / .67); if (v < 1 / 3) shake = Math.sin(fx.clock * 55); fx.after = null; }
    else if (fx.after) {
      const a = fx.after; a.t += dt; v = a.v; flash = a.gold;
      alpha = 1 - clamp01((a.t - (a.gold ? .45 : 0)) / .3);
      if (alpha > 0) on = power = true; else fx.after = null;
    } else if (fx.bar > 0) { // the line has had a rest, or the reel is over
      fx.bar = Math.max(0, fx.bar - dt * 3); alpha = fx.bar; on = fx.bar > 0;
      v = p === 'reel' ? clamp01(game.line) : p === 'lost' ? 0 : fx.barV;
    }
    fx.lineWas = p === 'reel' ? game.line : 1;
    show('bar', on && !card);
    if (!on) return;
    bar.style.opacity = alpha;
    bar.classList.toggle('flash', flash);
    bar.style.transform = `translateX(-50%) translate(${shake * .9}vmin,0)`;
    show('gold', power); show('mark', power);
    $('fill').style.clipPath = `inset(0 ${(1 - v) * 100}% 0 0 round 99px)`;
    $('fill').style.background = power ? '' : `hsl(${mixHue(red)} 80% 52%)`;
    $('mark').style.left = `clamp(5px, ${v * 100}%, 100% - 5px)`;
  }
  const mixHue = (k) => Math.round(125 * (1 - k) + 4 * k);
  function drawHearts(dt) {
    const h = fx.hearts, e = $('hearts');
    if (h) h.t += dt;
    if (!h || h.t > 1.4 || card) { fx.hearts = null; show('hearts', false); return; }
    if (e.dataset.left !== String(h.left) || e.hidden) {
      e.dataset.left = h.left;
      // whole ones red, older lost ones dark, the newest in two halves
      e.innerHTML = [0, 1, 2].map((i) => i !== h.left ? `<svg viewBox="0 0 40 38"><path d="${HEART}" fill="${i < h.left ? '#f0394f' : '#5b4a52'}"/></svg>`
        : `<svg viewBox="0 0 40 38"><g class="half"><path d="M20 35C8 27 3 20 3 13C3 7 7 3 12 3C16 3 19 6 20 9L16 17L22 23Z" fill="#f0394f"/></g><g class="half"><path d="M20 9C21 6 24 3 28 3C33 3 37 7 37 13C37 20 32 27 20 35L22 23L16 17Z" fill="#f0394f"/></g></svg>`).join('');
    }
    show('hearts', true);
    const at = head(), k = clamp01((h.t - .25) / .9);
    [...e.querySelectorAll('.half')].forEach((g, i) => { const s = i ? 1 : -1; g.style.transform = `translate(${s * (2 + 9 * k)}px,${16 * k * k}px) rotate(${s * (8 + 30 * k)}deg)`; g.style.transformOrigin = '20px 30px'; });
    const w = e.offsetWidth, gap = Math.min(at.w, at.h) * .14;
    const x = at.x + gap + w < at.w - 8 ? at.x + gap : at.x - gap - w, y = Math.max(8, Math.min(at.h - 60, at.y - e.offsetHeight / 2));
    const pop = h.t < .18 ? .4 + h.t / .18 * .8 : h.t < .28 ? 1.2 - (h.t - .18) * 2 : 1;
    e.style.transform = `translate(${x}px,${y}px) scale(${pop})`;
    e.style.opacity = 1 - clamp01((h.t - 1.15) / .25);
  }
  function drawPlus(dt) {
    const c = fx.plus, e = $('plus');
    if (c) c.t += dt;
    if (!c || c.t > .9 || card) { fx.plus = null; show('plus', false); return; }
    show('plus', true); text('plus', `+${c.n}`);
    const at = head(), u = Math.min(at.w, at.h) / 100;
    e.style.transform = `translate(${at.x - 8 * u - e.offsetWidth}px,${at.y - (4 + 16 * c.t) * u}px)`;
    e.style.opacity = 1 - clamp01((c.t - .55) / .35);
  }
  function hud(dt) {
    fx.clock += dt;
    const p = game.phase, idle = p === 'idle' && !card && !latch && !holding();
    for (const id of ['coins', 'menu', 'run', 'jump']) show(id, idle);
    if (idle) {
      text('count', String(coins));
      fx.jump = Math.max(0, fx.jump - dt);
      $('run').classList.toggle('on', fx.run); $('jump').classList.toggle('on', fx.jump > 0);
    }
    drawBar(dt); drawHearts(dt); drawPlus(dt);
    show('bang', p === 'bite' && !card);
    if (p === 'bite') $('bang').style.transform = `translate(-50%,-50%) scale(${1 + .25 * Math.max(0, 1 - game.t * 6)})`;
    const low = p === 'reel' && game.line < 1 / 3 && fx.wear < 3 && !card;
    show('red', low); if (low) $('red').style.opacity = .7 + .3 * Math.sin(fx.clock * 9);
    const side = p === 'drag' && !card ? sideNow() : 0;
    for (const [id, s] of [['glowL', -1], ['glowR', 1]]) $(id).style.opacity = side === s ? 1 : 0;
    const land = p === 'land' && !card;
    show('name', land);
    if (land) {
      const t = game.temper || '';
      text('fishName', `${t.charAt(0).toUpperCase()}${t.slice(1)} ${fish[1]}`.trim()); text('rare', fish[2]);
      text('streak', `${game.streak} in a row`); show('streak', game.streak >= 2);
    }
    show('lost', p === 'lost' && !card);
    if (p === 'lost') text('lost', LOST[game.why] || LOST.away);
    show('card', card && ready);
  }
  function draw(dt) { drawStage(game, renderer, cam, dt); hud(dt); }

  // ---------- loop ----------
  function fit() {
    const w = $('app').clientWidth, h = $('app').clientHeight;
    if (!renderer || !w || !h) return;
    renderer.setPixelRatio(ratio); renderer.setSize(w, h, false);
    cam.aspect = w / h; cam.updateProjectionMatrix();
  }
  // slow for a whole second: draw fewer pixels
  function judge(ms) {
    if (ms > 500) return; // a hitch, not the frame rate
    slowFor += ms; slowSum += ms; slowN++;
    if (slowFor < 1000) return;
    if (slowSum / slowN > 28 && ratio > .8) { ratio = Math.max(.8, ratio - .2); fit(); }
    slowFor = slowSum = slowN = 0;
  }
  function frame(now) {
    requestAnimationFrame(frame);
    if (paused || document.hidden) { last = 0; return; }
    const ms = last ? Math.max(0, now - last) : 0; last = now;
    const dt = Math.min(.1, ms / 1000);
    judge(ms);
    for (acc += dt; acc >= STEP; acc -= STEP) advance();
    draw(dt);
  }

  function start(streak) { newGame(streak || 0); card = false; hud(0); }
  function menu() { card = true; clear(); hud(0); }

  function listen() {
    const touch = $('touch');
    touch.addEventListener('pointerdown', (e) => {
      if (e.button > 0) return;
      e.preventDefault();
      finger(e.pointerId, e.clientX);
      if (ready) hud(0); // the buttons go the moment the finger lands
    });
    for (const n of ['pointerup', 'pointercancel']) addEventListener(n, (e) => lift(e.pointerId));
    // no long-press menu, double-tap zoom or pinch
    for (const e of [touch, $('gl')]) e.addEventListener('touchstart', (ev) => ev.preventDefault(), { passive: false });
    for (const n of ['contextmenu', 'dblclick', 'gesturestart', 'selectstart', 'dragstart']) addEventListener(n, (e) => e.preventDefault());
    addEventListener('touchmove', (e) => e.preventDefault(), { passive: false });
    const KEYS = { a: -1, arrowleft: -1, d: 1, arrowright: 1, ' ': 0 };
    addEventListener('keydown', (e) => {
      const k = e.key.toLowerCase();
      if (!(k in KEYS) || card || !ready || e.ctrlKey || e.metaKey || e.altKey) return;
      e.preventDefault();
      if (!e.repeat) { put(`key ${k}`, KEYS[k], k === ' ', k !== ' '); hud(0); }
    });
    addEventListener('keyup', (e) => lift(`key ${e.key.toLowerCase()}`));
    addEventListener('blur', clear);
    document.addEventListener('visibilitychange', () => { clear(); last = 0; });
    $('play').addEventListener('click', () => start(0));
    $('play6').addEventListener('click', () => start(6));
    $('menu').addEventListener('click', menu);
    // Run and Jump only light up here; walking is not part of this mockup
    $('run').addEventListener('pointerdown', (e) => { e.preventDefault(); fx.run = !fx.run; hud(0); });
    $('jump').addEventListener('pointerdown', (e) => { e.preventDefault(); fx.jump = .2; hud(0); });
    addEventListener('resize', fit);
    if (window.ResizeObserver) new ResizeObserver(fit).observe($('app'));
  }

  const fail = (msg, e) => { if (e) console.error(e); const l = $('load'); l.hidden = false; l.textContent = msg; };

  async function boot() {
    if (!window.THREE || typeof Game !== 'function' || typeof buildStage !== 'function') return fail('The game could not load. Please reload the page.');
    try {
      renderer = new THREE.WebGLRenderer({ canvas: $('gl'), antialias: true, powerPreference: 'high-performance' });
    } catch (e) { return fail('This phone or browser could not start the 3D picture (WebGL). Try another browser.', e); }
    renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    ratio = Math.min(1.5, devicePixelRatio || 1);
    cam = new THREE.PerspectiveCamera(60, 1, .3, 5200);
    $('gl').addEventListener('webglcontextlost', (e) => { e.preventDefault(); paused = true; fail('The 3D picture stopped. Please reload the page.'); });
    try {
      await buildStage();
      newGame(0); ready = true; fit(); draw(0);
    } catch (e) { return fail('The game could not load. Check your connection and reload the page.', e); }
    $('load').hidden = true;
    requestAnimationFrame(frame);
  }

  listen();
  window.__play = {
    get game() { return game; },
    state: () => game && { phase: game.phase, t: game.t, clock: game.clock, power: game.power, line: game.line, hearts: game.hearts, left: game.left, streak: game.streak, temper: game.temper, hard: game.hard, why: game.why, show: game.show, coins, ready, card, paused, ratio, hold: latch || holding(), side: sideNow() },
    start,
    press: (x, y) => { finger('test', x, y); if (ready) hud(0); },
    lift: () => { lift('test'); if (ready) hud(0); },
    pause: (on) => { paused = !!on; last = 0; acc = 0; },
    step: (seconds) => { if (!ready) return; const n = Math.round(seconds / STEP); for (let i = 0; i < n; i++) { advance(); hud(STEP); } draw(Math.min(.05, seconds)); },
    // which things are on the screen now
    hud: () => ['card', 'load', 'coins', 'menu', 'run', 'jump', 'bar', 'bang', 'red', 'hearts', 'plus', 'name', 'lost'].filter((id) => !$(id).hidden).concat(['glowL', 'glowR'].filter((id) => $(id).style.opacity === '1')),
  };
  boot();
})();
