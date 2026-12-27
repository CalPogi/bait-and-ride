// Loads the files, then lets you play a catch or watch one. __film lets a script step the film frame by frame.
{
  const canvas = $('gl'), frame = $('frame'), FILM = ['hard', 10, () => bot({ late: .16, sure: .82, seed: 7 })];
  let t = 0, mode = 'menu', playing = false, speed = 1, last = 0, dirty = true, renderer, cam, sound = null, heard = 0, muted = false, again = false;
  const keys = new Set(), fingers = new Map(), held = (...k) => k.some((x) => keys.has(x) || [...fingers.values()].includes(x));
  const fit = () => { const w = frame.clientWidth, h = frame.clientHeight; $('hud').style.transform = $('menu').style.transform = `scale(${w / 1600})`; if (renderer) { renderer.setSize(w, h, false); cam.aspect = w / h; dirty = true; } };
  const show = () => { draw(renderer, cam, Math.min(t, END - .001)); if (mode === 'play') return; $('seek').value = t / END * 1000; const S = STEPS(), k = S.findLastIndex((s) => s[1] <= t + .01); [...$('steps').children].forEach((b, i) => b.setAttribute('aria-pressed', i === k)); };
  const label = () => { $('play').textContent = playing ? 'Pause' : 'Play'; $('bar2').dataset.mode = document.body.dataset.mode = mode; };
  const jump = (s) => { t = heard = s; dirty = true; };
  const wake = () => { if (!sound) try { sound = new Sound(new AudioContext()); } catch { return; } sound.ctx.resume(); };
  const menu = (title, note) => { mode = 'menu'; $('menu').hidden = false; $('menuT').textContent = title; $('menuS').textContent = note; keys.clear(); fingers.clear(); label(); };
  const film = () => { wake(); $('menu').hidden = true; mode = 'film'; start_run(...FILM.slice(0, 2), FILM[2]()); playing = true; jump(0); label(); };
  const ride = (level) => { wake(); $('menu').hidden = true; mode = 'play'; playing = true; start_run(level, Math.floor(Math.random() * 1e9)); jump(again ? LEAVE - .3 : BITE - .6); again = true; label(); frame.focus({ preventScroll: true }); };
  const tick = (now) => {
    const dt = last ? Math.min(.05, (now - last) / 1000) : 0; last = now;
    if (playing && mode !== 'menu') {
      t += dt * (mode === 'film' ? speed : 1); dirty = true;
      if (mode === 'play') { advance(t, (held('d', 'arrowright') ? 1 : 0) - (held('a', 'arrowleft') ? 1 : 0), held(' ', 'reel')); if (t > FAIL + 2.6) menu(run.over === 'snap' ? 'The line snapped!' : 'It got away!', `It had ${Math.max(1, Math.round(now_left() * 100))}% of its strength left. Try again?`); else if (t > END - .1) menu('You caught it!', 'Go again, or try a harder one?'); }
      else if (t >= END) jump(0);
      if (sound && !muted && t > heard && t - heard < .3 && (mode === 'play' || speed === 1)) sound.frame(heard, t, sound.ctx.currentTime + .01); heard = t;
    }
    if (sound) sound.out.gain.setTargetAtTime(playing && mode !== 'menu' && !muted && (mode === 'play' || speed === 1) ? 1.5 : 0, sound.ctx.currentTime, .05);
    if (dirty) { dirty = false; show(); } requestAnimationFrame(tick);
  };
  const now_left = () => run.left;
  const texture = (url, srgb) => new Promise((ok, no) => new THREE.TextureLoader().load(url, (x) => { x.flipY = false; x.anisotropy = 4; if (srgb) { x.colorSpace = THREE.SRGBColorSpace; x.wrapS = x.wrapT = THREE.RepeatWrapping; } ok(x); }, undefined, () => no(new Error(url))));
  const json = async (url) => { const r = await fetch(url); if (!r.ok) throw new Error(url); return r.json(); };
  async function start() {
    renderer = new THREE.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: true }); renderer.setPixelRatio(Math.min(1.5, devicePixelRatio || 1)); renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    cam = new THREE.PerspectiveCamera(60, 16 / 9, .3, 5200);
    const names = ['golden-turtle', 'clownfish', 'blue-tang'];
    const [map, fish, wood, nature, seaT, ...sheets] = await Promise.all([json('map.json'), json('fish.json'), texture('trim-wood.webp', 1), texture('trim-nature.webp', 1), texture('trim-sea.webp', 1), ...names.map((n) => texture(`sheet-${n}.webp`))]);
    await loadMap(map, { wood, nature, sea: seaT }); names.forEach((n, i) => new Fish(n, fish[n], sheets[i], i * 7.3 + 1)); lay_out(); start_run(...FILM.slice(0, 2), FILM[2]()); fit();
    $('steps').innerHTML = STEPS().map(([n]) => `<button type="button">${n}</button>`).join(''); [...$('steps').children].forEach((b, i) => b.addEventListener('click', () => { if (mode !== 'film') film(); jump(STEPS()[i][1]); playing = true; label(); }));
    await document.fonts?.ready; label(); show(); $('load').remove(); if (!window.__step) requestAnimationFrame(tick); else $('menu').hidden = true;
    window.__film = { get end() { return END; }, at: (s) => { t = s; show(); }, get marks() { return STEPS(); }, info: () => renderer.info.render, state: () => ({ t, mode, over: run.over, done: DONE, leap: LEAP, heaves: HEAVES.length, ...run.log.at(-1) }), Sound, ride };
  }
  $('play').addEventListener('click', () => { if (mode === 'menu') return film(); playing = !playing; label(); });
  $('slow').addEventListener('click', (e) => { speed = speed === 1 ? .35 : 1; e.currentTarget.setAttribute('aria-pressed', speed !== 1); });
  $('mute').addEventListener('click', (e) => { muted = !muted; e.currentTarget.textContent = muted ? 'Sound off' : 'Sound on'; });
  $('quit').addEventListener('click', () => menu('Catch it yourself', 'Pick how hard the fish pulls'));
  $('watch').addEventListener('click', film); for (const b of document.querySelectorAll('[data-level]')) b.addEventListener('click', () => ride(b.dataset.level));
  $('seek').addEventListener('input', (e) => { if (mode !== 'film') return; playing = false; label(); jump(e.target.value / 1000 * END); });
  const press = () => heave(t);
  const KEYS = ['a', 'd', ' ', 'arrowleft', 'arrowright'];
  addEventListener('keydown', (e) => { const k = e.key.toLowerCase(); if (mode !== 'play' || !KEYS.includes(k)) return; e.preventDefault(); if (e.repeat) return; keys.add(k); if (k === ' ') press(); });
  addEventListener('keyup', (e) => keys.delete(e.key.toLowerCase())); addEventListener('blur', () => { keys.clear(); fingers.clear(); });
  // touch and mouse: the two arrows steer, anywhere else reels
  frame.addEventListener('pointerdown', (e) => { if (mode !== 'play') return; e.preventDefault(); const r = frame.getBoundingClientRect(), x = (e.clientX - r.left) / r.width * 1600, y = (e.clientY - r.top) / r.height * 900; const key = y > 700 && x < 182 ? 'a' : y > 700 && x < 360 ? 'd' : 'reel'; fingers.set(e.pointerId, key); if (key === 'reel') press(); });
  for (const n of ['pointerup', 'pointercancel']) addEventListener(n, (e) => fingers.delete(e.pointerId));
  frame.addEventListener('contextmenu', (e) => { if (mode === 'play') e.preventDefault(); });
  canvas.addEventListener('click', () => { if (mode === 'film') $('play').click(); });
  new ResizeObserver(fit).observe(frame);
  start().catch((e) => { console.error(e); $('load').textContent = 'The game could not load here. Try a desktop browser with 3D graphics on.'; });
}
