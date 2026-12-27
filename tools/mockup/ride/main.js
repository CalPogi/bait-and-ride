// Loads the files, then plays the film. __film lets a script step it frame by frame.
{
  const canvas = $('gl'), frame = $('frame'), still = matchMedia('(prefers-reduced-motion: reduce)');
  const say = (s) => { $('load').textContent = s; };
  let t = 0, playing = !still.matches, speed = 1, last = 0, ready = false, dirty = true, renderer, cam;
  const fit = () => { const w = frame.clientWidth, h = frame.clientHeight; $('hud').style.transform = `scale(${w / 1600})`; if (renderer) { renderer.setSize(w, h, false); cam.aspect = w / h; dirty = true; } };
  const show = () => { draw(renderer, cam, Math.min(t, END - .001)); $('seek').value = t / END * 1000; const S = STEPS(), at = S.filter((s) => s[1] <= t + .01).pop(); [...$('steps').children].forEach((b, i) => b.setAttribute('aria-pressed', S[i] === at || S[i][0] === at[0])); };
  const label = () => { $('play').textContent = playing ? 'Pause' : 'Play'; };
  const loop = (now) => { const dt = last ? Math.min(.1, (now - last) / 1000) : 0; last = now; if (playing) { t = (t + dt * speed) % END; dirty = true; } if (dirty) { dirty = false; show(); } requestAnimationFrame(loop); };
  const texture = (url, srgb) => new Promise((ok, no) => new THREE.TextureLoader().load(url, (x) => { x.flipY = false; x.anisotropy = 4; if (srgb) { x.colorSpace = THREE.SRGBColorSpace; x.wrapS = x.wrapT = THREE.RepeatWrapping; } ok(x); }, undefined, () => no(new Error(url))));
  const json = async (url) => { const r = await fetch(url); if (!r.ok) throw new Error(url); return r.json(); };
  async function start() {
    renderer = new THREE.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: true }); renderer.setPixelRatio(Math.min(1.5, devicePixelRatio || 1)); renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    cam = new THREE.PerspectiveCamera(60, 16 / 9, .3, 5200);
    const names = ['golden-turtle', 'clownfish', 'blue-tang'];
    const [map, fish, wood, nature, seaT, ...sheets] = await Promise.all([json('map.json'), json('fish.json'), texture('trim-wood.webp', 1), texture('trim-nature.webp', 1), texture('trim-sea.webp', 1), ...names.map((n) => texture(`sheet-${n}.webp`))]);
    await loadMap(map, { wood, nature, sea: seaT }); names.forEach((n, i) => new Fish(n, fish[n], sheets[i], i * 7.3 + 1)); plan(); lay_coins(); fit(); ready = true;
    $('steps').innerHTML = STEPS().map(([n]) => `<button type="button">${n}</button>`).join(''); [...$('steps').children].forEach((b, i) => b.addEventListener('click', () => { t = STEPS()[i][1]; playing = true; label(); dirty = true; }));
    await document.fonts?.ready; label(); show(); $('load').remove(); if (!window.__step) requestAnimationFrame(loop);
    window.__film = { end: END, at: (s) => { t = s; show(); }, marks: STEPS(), info: () => renderer.info.render };
  }
  $('play').addEventListener('click', () => { playing = !playing; label(); });
  $('slow').addEventListener('click', (e) => { speed = speed === 1 ? .35 : 1; e.currentTarget.setAttribute('aria-pressed', speed !== 1); });
  $('seek').addEventListener('input', (e) => { t = e.target.value / 1000 * END; playing = false; label(); dirty = true; });
  canvas.addEventListener('click', () => $('play').click());
  new ResizeObserver(fit).observe(frame);
  start().catch((e) => { console.error(e); say('The film could not load here. Try a desktop browser with 3D graphics on.'); });
}
