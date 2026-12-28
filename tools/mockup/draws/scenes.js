// The painted backdrops of the Draws page, shot from the game's own map pieces (tools/mockup/ride/world.js) under four skies.
// __shoot(name) draws one; shoot-scenes.js saves them. Colours are sRGB hex.
const LOOKS = {
  // Spirits: a crystal lagoon at the pink end of dusk
  spirits: { size: [1600, 720], fov: 38, cam: [0, 13, 64], at: [0, 12, 0], top: '#3d2f8f', mid: '#b265c9', low: '#ffc3cf', deep: '#4b3aa0', shallow: '#c77fd8', web: '#ffd9f2', fog: '#e7a3d0', near: 160, far: 1200, sun: '#ffd0e0', sunI: 1.5, hemi: ['#d9b8ff', '#7a5fae', 1.7], stars: .8, moon: [.17, .185, '#fff1e2', .06] },
  // Rods: the main island by night, lamps lit, under the Milky Way
  rods: { size: [1600, 720], fov: 30, cam: [-150, 17, 300], at: [30, 62, 0], map: true, top: '#0a1040', mid: '#23307f', low: '#4d67b8', deep: '#0c1f5c', shallow: '#1f55a0', web: '#8fd0ff', fog: '#3a529f', near: 260, far: 1500, sun: '#a9c2ff', sunI: 1.0, hemi: ['#8fa8ff', '#2b2f66', 1.15], stars: 1.6, milky: 1, slip: .12, moon: [.13, .27, '#eaf2ff', .05] },
  // Boards: a ramp on open water with the sun going down behind it
  boards: { size: [1600, 720], fov: 40, cam: [0, 9, 74], at: [0, 14, 0], top: '#2b62c9', mid: '#ff9a6b', low: '#ffe08a', deep: '#0f6fae', shallow: '#27b9c9', web: '#fff0b8', fog: '#ffc98a', near: 220, far: 1500, sun: '#ffd49a', sunI: 2.2, hemi: ['#ffe2c4', '#a5749a', 1.7], stars: 0, moon: [.16, .115, '#fff6cf', .075], clouds: 1 },
  // The pull: a tall night sky over open sea, for the star to fall through
  sky: { size: [1600, 1800], fov: 62, cam: [0, 8, 90], at: [0, 31.3, 0], top: '#070b30', mid: '#1d2a7c', low: '#5a6fd0', deep: '#0a1a55', shallow: '#1d4fa6', web: '#8fd0ff', fog: '#4459b4', near: 200, far: 1300, sun: '#a9c2ff', sunI: 1.0, hemi: ['#8fa8ff', '#2b2f66', 1.1], stars: 1.8, milky: 1, moon: [.40, .36, '#eaf2ff', .034] },
};
{
  const C = (h) => new T3.Color(h), lin = (h) => { const c = new T3.Color().setStyle(h, T3.LinearSRGBColorSpace); return `vec3(${c.r.toFixed(3)},${c.g.toFixed(3)},${c.b.toFixed(3)})`; };
  const NOISE = `float hh(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);float r=0.;for(int k=0;k<8;k++){vec3 o=vec3(float(k&1),float((k>>1)&1),float((k>>2)&1));vec3 w=mix(1.-f,f,o);r+=hh(i+o)*w.x*w.y*w.z;}return r;}
float fbm(vec3 p){float a=.5,s=0.;for(int i=0;i<5;i++){s+=a*vn(p);p=p*2.03+7.1;a*=.5;}return s;}`;
  const skyMat = (L) => new T3.ShaderMaterial({ side: T3.BackSide, depthWrite: false, fog: false, vertexShader: 'varying vec3 d;void main(){d=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    uniforms: { m: { value: L.moonDir }, ax: { value: L.band || V(1, 0, 0) } }, fragmentShader: `varying vec3 d;uniform vec3 m,ax;${NOISE}
float field(vec3 p,float s,float cut,float r){vec3 q=p*s,i=floor(q),f=fract(q)-.5;float h=hh(i);vec3 o=(vec3(hh(i+3.1),hh(i+5.7),hh(i+9.2))-.5)*.6;return step(cut,h)*smoothstep(r,r*.25,length(f-o))*(.35+.65*hh(i+1.7));}
void main(){vec3 n=normalize(d);float y=max(n.y,0.);
 vec3 c=mix(${lin(L.low)},${lin(L.mid)},smoothstep(.0,${L.map ? '.16' : '.22'},y));c=mix(c,${lin(L.top)},smoothstep(.12,.62,y));
 ${L.milky ? `{float b=dot(n,ax);float w=exp(-b*b*16.),cl=fbm(n*5.+2.),dk=fbm(n*9.+11.);c+=w*(vec3(.30,.22,.62)*smoothstep(.30,.75,cl)+vec3(.55,.35,.60)*smoothstep(.5,.85,cl)*exp(-b*b*70.))*(1.-.6*smoothstep(.45,.7,dk))*smoothstep(.02,.25,y);c+=field(n,150.,.86,.34)*w*.9;}` : ''}
 ${L.stars ? `float st=field(n,46.,.93,.13)+field(n,95.,.95,.20)*.8+field(n,170.,.965,.28)*.6;c+=st*${L.stars.toFixed(2)}*smoothstep(.04,.30,y);` : ''}
 float a=acos(clamp(dot(n,m),-1.,1.));c=mix(c,${lin(L.moon[2])},.60*exp(-a*7.));c=mix(c,${lin(L.moon[2])},.35*exp(-a*2.4));c=mix(c,${lin(L.moon[2])},smoothstep(${L.moon[3]},${(L.moon[3] * .92).toFixed(4)},a));
 gl_FragColor=vec4(pow(min(c,1.),vec3(2.2)),1.);
 #include <colorspace_fragment>
}` });
  const seaBase = sea.material.fragmentShader;
  const seaMat = (L) => { const m = sea.material.clone(); m.uniforms = { ...seaU, moon: { value: L.moonDir } };
    m.fragmentShader = seaBase.replace('uniform vec3 fogC', 'uniform vec3 moon;uniform vec3 fogC').replace('vec3(.035,.52,.78),vec3(.06,.74,.85)', `${lin(L.deep)},${lin(L.shallow)}`).replace('vec3(.03,.62,.80),.55', `mix(${lin(L.deep)},${lin(L.shallow)},.5),.55`)
      .replace('c+=vec3(.13,.20,.17)', `c+=${lin(L.web)}*.30`).replace('c+=vec3(.05,.10,.10)', `c+=${lin(L.web)}*.12`).replace('c+=vec3(.05,.08,.08)', `c+=${lin(L.web)}*.07`)
      // the path of light under the moon or sun, broken into brush dashes
      .replace(' c=pow(min(c', ` {vec2 dir=normalize(moon.xz),v2=normalize(w.xz-cameraPosition.xz);float off=abs(atan(v2.x*dir.y-v2.y*dir.x,dot(v2,dir)));float dash=n1(vec2(dot(w.xz,vec2(-dir.y,dir.x))*.10,dot(w.xz,dir)*.55*(1.-.6*smoothstep(40.,500.,d))+t));float g=exp(-off*off*260.)*.9+exp(-off*off*30.)*.35;c=mix(c,${lin(L.moon[2])},clamp(g*smoothstep(.42,.60,dash),0.,.95));c+=${lin(L.moon[2])}*exp(-off*off*18.)*.10*smoothstep(20.,300.,d);}\n c=pow(min(c`);
    return m; };
  const cloud = (L) => { clouds.visible = !!L.clouds; clouds.children.forEach((m, i) => { m.material.color.set(i % 2 ? '#ffb48c' : '#ffd9ae'); m.material.opacity = .92; m.scale.setScalar(.8); m.position.y = Math.abs(m.position.y) * .8 + 90; }); };
  const glows = []; const soft2 = paint(128, 128, (g) => { const r = g.createRadialGradient(64, 64, 0, 64, 64, 64); r.addColorStop(0, 'rgba(255,255,255,1)'); r.addColorStop(.25, 'rgba(255,255,255,.42)'); r.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = r; g.fillRect(0, 0, 128, 128); });
  const glowAt = (p, s, c, o = .8) => { const m = new T3.Sprite(new T3.SpriteMaterial({ map: soft2, color: c, opacity: o, transparent: true, depthWrite: false, blending: T3.AdditiveBlending, fog: false })); m.position.copy(p); m.scale.setScalar(s); m.renderOrder = 8; scene.add(m); glows.push(m); };
  const loose = [], place = (n, x, y, z, r, s) => { const p = piece(n, s); p.visible = true; p.position.set(x, y, z); p.rotation.y = r; loose.push(p); return p; };
  const SETS = {
    spirits() {
      place('Crystals1', -46, -1, -34, .5, .95); place('Crystals2', 52, -1, -48, 1.8, 1.0); place('Crystals2', -86, -1, -86, .2, 1.35); place('Crystals1', 96, -1, -110, 2.4, 1.5);
      place('CrystalSmall', -29, -.6, 17, .3, 2.0); place('CrystalSmall', 33, -.6, 12, 2.2, 2.4); place('SeaArch', -18, -2, -170, .15, 1.0);
      for (const [n, x, z, r, s] of [['CoralPink', -36, 24, .4, 1.7], ['CoralViolet', -24, 28, 1.4, 1.3], ['CoralOrange', 40, 24, 2.2, 1.5], ['CoralPink', 28, 29, 2.9, 1.2], ['CoralViolet', 47, 6, .9, 2.0]]) place(n, x, 0, z, r, s);
      for (const [x, y, z, s] of [[-46, 14, -30, 60], [52, 16, -42, 62], [-29, 3, 18, 22], [33, 4, 14, 26], [-86, 20, -80, 70], [96, 22, -104, 80]]) glowAt(V(x, y, z), s, '#c98bff', .38);
    },
    rods() { for (const p of ['LampPost', 'LampTall']) for (const e of spots[p] || []) { const q = V(0, p === 'LampTall' ? 9 : 6.5, 0).applyMatrix4(e.M); glowAt(q, 15, '#ffb84d', .75); } const l = V(0, 41, 0).applyMatrix4(spots.Lighthouse[0].M); glowAt(l, 70, '#ffe08a', .9); glowAt(l, 160, '#ffcf70', .32); },
    boards() {
      place('Ramp', 27, 0, -34, .35, 1.25); place('Isle', -78, -1, -120, .4, 1.1); place('Palm1', -84, 3, -118, .4, 2.0); place('Palm2', -70, 3, -112, 2, 2.1); place('Palm3', -95, 3, -128, 1, 2.2); place('Boulder2', -50, -1, -104, 1, 4); place('SeaRock', 118, -2, -190, .6, 1.2); place('SeaRock2', -160, -2, -260, .6, 1.4); place('Buoy', -14, -.6, 4, .2, 1.5); place('Buoy', 46, -.6, -4, .2, 1.5);
    },
    sky() { place('SeaArch', -120, -2, -190, .3, 1.2); place('IcePeak1', 210, -6, -420, .3, 1.0); place('SeaRock', 100, -2, -120, .6, 1.0); place('SeaRock2', -60, -2, -90, 1.6, .8); place('Crystals1', 150, -1, -200, .4, 1.4); glowAt(V(150, 20, -190), 90, '#a58bff', .4); },
  };
  let ren, cam;
  window.__shoot = (name) => {
    const L = LOOKS[name], [w, h] = L.size; for (const g of glows.splice(0)) scene.remove(g); for (const p of loose.splice(0)) scene.remove(p);
    for (const o of scene.children) o.visible = [sky, sea, world, clouds].includes(o) || o.isLight || o === sun.target; world.visible = !!L.map;
    const el = L.moon[1], az = L.moon[0]; let dir = V(az, Math.tan(el), -1).normalize(); const p = V(...L.cam), at = V(...L.at);
    if (L.map) { const turn = new T3.Matrix4().makeRotationY(Math.PI - 80 * Math.PI / 180); p.applyMatrix4(turn); at.applyMatrix4(turn); const f = at.clone().sub(p).setY(0).normalize(); dir = f.clone().add(V(-f.z, 0, f.x).multiplyScalar(az)).setY(Math.tan(el)).normalize(); }
    { const f = at.clone().sub(p).normalize(), r = V(-f.z, 0, f.x).normalize(), u = r.clone().cross(f); L.band = r.multiplyScalar(.80).add(u.multiplyScalar(.58)).add(f.multiplyScalar(L.slip || 0)).normalize(); }
    L.moonDir = dir; sky.material = skyMat(L); sky.position.copy(p); sea.material = seaMat(L); cloud(L); seaU.t.value = 3; scene.fog.color.copy(C(L.fog)); scene.fog.near = L.near; scene.fog.far = L.far; seaU.fogC.value = C(L.fog);
    sun.color.copy(C(L.sun)); sun.intensity = L.sunI; const key = dir.clone().multiplyScalar(.4).add(p.clone().sub(at).normalize().multiplyScalar(.6)).add(V(.3, .7, 0)); sun.position.copy(at).addScaledVector(key, 100); sun.target.position.copy(at); sun.castShadow = false;
    scene.traverse((o) => { if (o.isHemisphereLight) { o.color.copy(C(L.hemi[0])); o.groundColor.copy(C(L.hemi[1])); o.intensity = L.hemi[2]; } });
    from.copy(p); SETS[name](); for (const e of ['Plot1', 'Plot2', 'Next']) if (groups[e]) groups[e].visible = false;
    ren.setPixelRatio(1); ren.setSize(w, h); cam.fov = L.fov; cam.aspect = w / h; cam.position.copy(p); cam.lookAt(at); cam.updateProjectionMatrix(); ren.render(scene, cam);
  };
  const texture = (url) => new Promise((ok, no) => new T3.TextureLoader().load(url, (x) => { x.flipY = false; x.anisotropy = 8; x.colorSpace = T3.SRGBColorSpace; x.wrapS = x.wrapT = T3.RepeatWrapping; ok(x); }, undefined, no));
  (async () => {
    ren = new T3.WebGLRenderer({ canvas: $('gl'), antialias: true, preserveDrawingBuffer: true }); cam = new T3.PerspectiveCamera(40, 2, .3, 5200);
    const [map, wood, nature, s] = await Promise.all([fetch('map.json').then((r) => r.json()), texture('trim-wood.webp'), texture('trim-nature.webp'), texture('trim-sea.webp')]);
    await loadMap(map, { wood, nature, sea: s }); window.__ready = 1;
  })();
}
var from = V();
