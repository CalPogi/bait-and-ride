// Loads the files, then lets you play a catch or watch one. __film lets a script step the film frame by frame.
{
  const canvas = $('gl'), frame = $('frame'), FILMS = { easy: [4, () => bot({ late: .16, sure: .68, seed: 7 })], medium: [4, () => bot({ late: .16, sure: .68, seed: 7 })], hard: [10, () => bot({ late: .16, sure: .68, seed: 7 })] }, seen = new Set();
  let t = 0, mode = 'menu', lost = false, playing = false, speed = 1, last = 0, dirty = true, renderer, cam;
  const keys = new Set(), fingers = new Map(), held = (...k) => k.some((x) => keys.has(x) || [...fingers.values()].includes(x));
  const fit = () => { const w = frame.clientWidth, h = frame.clientHeight; $('hud').style.transform = $('menu').style.transform = `scale(${w / 1600})`; if (renderer) { renderer.setSize(w, h, false); cam.aspect = w / h; dirty = true; } };
  const show = () => { draw(renderer, cam, Math.min(t, END - .001)); if (mode === 'play') return; $('seek').value = real_time(t) / (REEL.length * FRAME) * 1000; const S = STEPS(), k = S.findLastIndex((s) => s[1] <= t + .01); [...$('steps').children].forEach((b, i) => b.setAttribute('aria-pressed', i === k)); };
  const label = () => { $('play').textContent = playing ? 'Pause' : 'Play'; $('bar2').dataset.mode = document.body.dataset.mode = mode; };
  const jump = (s) => { t = s; dirty = true; };
  const menu = (title, note) => { mode = 'menu'; $('skip').hidden = true; now_in = null; lost = FAIL < NEVER && title !== 'Catch it yourself'; $('menu').hidden = false; $('menuT').textContent = title; $('menuS').textContent = note; keys.clear(); fingers.clear(); label(); };
  const choose = () => menu('Catch it yourself', 'Pick what is on the line');
  const load_film = (level) => { const [seed, play] = FILMS[level]; start_run(level, seed, play()); cut_film(); marks(); };
  const film = (level = 'hard') => { $('menu').hidden = true; mode = 'film'; load_film(level); playing = true; jump(0); label(); };
  const ride = (level, quick) => { $('menu').hidden = true; mode = 'play'; playing = true; start_run(level, Math.floor(Math.random() * 1e9), null, !quick); jump(quick ? LEAVE - .3 : 0); label(); frame.focus({ preventScroll: true }); };
  const tick = (now) => {
    const dt = last ? Math.min(.05, (now - last) / 1000) : 0; last = now;
    if (playing && mode !== 'menu') {
      t += dt * rate(t) * (mode === 'film' ? speed : 1); dirty = true;
      if (mode === 'play') { cast_by_hand(t, dt, held(' ', 'reel')); const s = scene_at(t); if (now_in && s?.[0] !== now_in) seen.add(now_in); now_in = s?.[0]; $('skip').hidden = !(s && seen.has(s[0])); advance(t, (held('d', 'arrowright') ? 1 : 0) - (held('a', 'arrowleft') ? 1 : 0), held(' ', 'reel')); if (t > FAIL + 2.6) menu(run.over === 'snap' ? 'The line snapped!' : 'It got away!', `It had ${Math.max(1, Math.round(now_left() * 100))}% of its strength left. Try again?`); else if (t > END - .1) menu('You caught it!', 'Go again, or try a harder one?'); }
      else if (t >= END) choose();
    }
    if (dirty) { dirty = false; show(); } requestAnimationFrame(tick);
  };
  let now_in = null; const skip = () => { const s = mode === 'play' && scene_at(t); if (s && seen.has(s[0])) { jump(s[2]); keys.clear(); fingers.clear(); } };
  const now_left = () => run.left;
  const texture = (url, srgb) => new Promise((ok, no) => new THREE.TextureLoader().load(url, (x) => { x.flipY = false; x.anisotropy = 4; if (srgb) { x.colorSpace = THREE.SRGBColorSpace; x.wrapS = x.wrapT = THREE.RepeatWrapping; } ok(x); }, undefined, () => no(new Error(url))));
  const json = async (url) => { const r = await fetch(url); if (!r.ok) throw new Error(url); return r.json(); };
  function marks() { $('steps').innerHTML = STEPS().map(([n]) => `<button type="button">${n}</button>`).join(''); [...$('steps').children].forEach((b, i) => b.addEventListener('click', () => { if (mode !== 'film') { mode = 'film'; $('menu').hidden = true; } jump(STEPS()[i][1]); playing = true; label(); })); }
  async function start() {
    renderer = new THREE.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: true }); renderer.setPixelRatio(Math.min(1.5, devicePixelRatio || 1)); renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    cam = new THREE.PerspectiveCamera(60, 16 / 9, .3, 5200);
    const names = ['golden-turtle', 'orca', 'clownfish', 'blue-tang', 'pufferfish'];
    const [map, fish, wood, nature, seaT, ...sheets] = await Promise.all([json('map.json'), json('fish.json'), texture('trim-wood.webp', 1), texture('trim-nature.webp', 1), texture('trim-sea.webp', 1), ...names.map((n) => texture(`sheet-${n}.webp`))]);
    await loadMap(map, { wood, nature, sea: seaT }); names.forEach((n, i) => new Fish(n, fish[n], sheets[i], i * 7.3 + 1)); lay_out(); load_film('hard'); fit();
    await document.fonts?.ready; label(); show(); $('load').remove(); if (!window.__step) requestAnimationFrame(tick); else $('menu').hidden = true;
    window.__g = (s) => gdraw(renderer, cam, s); window.__film = { get end() { return REEL.length * FRAME; }, at: (s) => { t = film_time(s); show(); }, get marks() { return STEPS().map(([n, x]) => [n, +real_time(x).toFixed(2)]); }, film: load_film, skip, info: () => renderer.info.render, state: () => ({ t, mode, over: run.over, done: DONE, leap: LEAP, heaves: HEAVES.length, ...run.log.at(-1) }), ride };
  }
  $('play').addEventListener('click', () => { if (mode === 'menu') return film(); playing = !playing; label(); });
  $('slow').addEventListener('click', (e) => { speed = speed === 1 ? .35 : 1; e.currentTarget.setAttribute('aria-pressed', speed !== 1); });
  $('quit').addEventListener('click', choose); $('back').addEventListener('pointerdown', (e) => e.stopPropagation()); $('back').addEventListener('click', choose);
  for (const b of document.querySelectorAll('[data-film]')) b.addEventListener('click', () => film(b.dataset.film)); $('skip').addEventListener('pointerdown', (e) => e.stopPropagation()); $('skip').addEventListener('click', () => { skip(); frame.focus({ preventScroll: true }); }); for (const b of document.querySelectorAll('[data-level]')) b.addEventListener('click', () => ride(b.dataset.level, lost));
  $('seek').addEventListener('input', (e) => { if (mode !== 'film') return; playing = false; label(); jump(film_time(e.target.value / 1000 * REEL.length * FRAME)); });
  const press = () => { if (mine) mine.press = t; heave(t); };
  const KEYS = ['a', 'd', ' ', 'arrowleft', 'arrowright'];
  addEventListener('keydown', (e) => { const k = e.key.toLowerCase(); if (k === 'escape' && mode !== 'menu') choose(); if (mode === 'play' && k === 'e') skip(); if (mode !== 'play' || !KEYS.includes(k)) return; e.preventDefault(); if (e.repeat) return; keys.add(k); if (k === ' ') press(); });
  addEventListener('keyup', (e) => keys.delete(e.key.toLowerCase())); addEventListener('blur', () => { keys.clear(); fingers.clear(); });
  // touch and mouse: the two arrows steer, anywhere else reels
  frame.addEventListener('pointerdown', (e) => { if (mode !== 'play') return; e.preventDefault(); const r = frame.getBoundingClientRect(), x = (e.clientX - r.left) / r.width * 1600, y = (e.clientY - r.top) / r.height * 900; const key = y > 700 && x < 182 ? 'a' : y > 700 && x < 360 ? 'd' : 'reel'; fingers.set(e.pointerId, key); if (key === 'reel') press(); });
  for (const n of ['pointerup', 'pointercancel']) addEventListener(n, (e) => fingers.delete(e.pointerId));
  frame.addEventListener('contextmenu', (e) => { if (mode === 'play') e.preventDefault(); });
  canvas.addEventListener('click', () => { if (mode === 'film') $('play').click(); });
  new ResizeObserver(fit).observe(frame);
  start().catch((e) => { console.error(e); $('load').textContent = 'The game could not load here. Try a desktop browser with 3D graphics on.'; });
}
