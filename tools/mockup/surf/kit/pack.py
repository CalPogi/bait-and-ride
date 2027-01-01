# pack.py SURF_SRC OUT: makes wave.js and wave-ride.js for other stages from ocean.js + ride2.js (the same files the film uses) and ride-kit.js
import sys,pathlib
A,B=map(pathlib.Path,sys.argv[1:3]);o=(A/'ocean.js').read_text();w=(A/'ride2.js').read_text();k=(A/'ride-kit.js').read_text()
def rep(s,a,b):
    assert s.count(a)==1,(s.count(a),a[:80]); return s.replace(a,b)
# the sea fades in over the stage's own sea, and the wave grows from nothing (RISE)
o=rep(o,"far: { value: 1 }","far: { value: 1 }, look: { value: 1 }")
o=rep(o,"side: T3.BackSide, depthWrite: false, uniforms: seaW","side: T3.BackSide, depthWrite: false, transparent: true, uniforms: seaW")
o=rep(o,"fragmentShader: 'varying vec3 d;' + SKYGL","fragmentShader: 'varying vec3 d;uniform float look;' + SKYGL");o=rep(o,"smoothstep(-.02,.13,e.y));gl_FragColor=vec4(c,1.);","smoothstep(-.02,.13,e.y));gl_FragColor=vec4(c,look);")
o=rep(o,"this.mesh = new T3.Mesh(g, new T3.ShaderMaterial({ side: T3.DoubleSide, uniforms: seaW,\n","this.mesh = new T3.Mesh(g, new T3.ShaderMaterial({ side: T3.DoubleSide, transparent: true, uniforms: seaW,\n")
o=rep(o,"uniform float H,mist;","uniform float H,mist,look;");o=rep(o,"*.96);\n gl_FragColor=vec4(c,1.);","*.96);\n gl_FragColor=vec4(c,look);")
o=rep(o,"this.mesh.frustumCulled = false; scene.add(this.mesh);\n  }\n  // slow rise","this.mesh.frustumCulled = false; this.mesh.renderOrder = -10; this.ox = 0; scene.add(this.mesh);\n  }\n  // slow rise")
o=rep(o,"h: H0 * this.grow *","h: H0 * RISE *");o=rep(o,"x: mix(26 * Math.sin(q * .0062 + .6), 0, a) }","x: this.ox + mix(26 * Math.sin(q * .0062 + .6), 0, a) }")
o=rep(o,"return y + .9 * Math.sin(x * .05","return 1.7 * RISE + RISE * y + RISE * .9 * Math.sin(x * .05");o=rep(o,"+ .6 * Math.sin(z * .06","+ RISE * .6 * Math.sin(z * .06")
o=o.replace("H0 * GW.grow","H0 * RISE")
w=rep(w,w[w.index("for (const o of [sky, clouds"):w.index("board.clear(); const CY")],"")
w=rep(w,"board.clear(); const CY","const darkBoard = new T3.Group(); darkBoard.visible = false; const CY").replace("board.add(top, under)","darkBoard.add(top, under)").replace("board.add(f, tip)","darkBoard.add(f, tip)")
w=rep(w,"const from = V(), to = V(), GW","board.add(darkBoard);\nconst from = V(), to = V(), GW").replace("H0 * GW.grow","H0 * RISE")
w=rep(w,"cam.lookAt(to); sky2","cam.lookAt(to); S.cam.from = from; S.cam.to = to; sky2")
w=rep(w,"glows.forEach((g, i) => { const tail","glows.forEach((g, i) => { g.visible = true; const tail")
o=rep(o,"update(z, t) { this.z = z; this.t = t;","update(z, t) { const key = z + '/' + t + '/' + RISE + '/' + this.ox; if (key === this.key) return; this.key = key; this.z = z; this.t = t;")
# turn the stage's look into the clip's look for the ride, and put it back after
w+="""
let kept = null; const LIGHTS = scene.children.filter((l) => l.isHemisphereLight);
function dress() { if (kept) return; kept = { vis: [], em: [], fog: scene.fog, hemi: LIGHTS.map((l) => [l.color.clone(), l.groundColor.clone(), l.intensity]), sun: [sun.color.clone(), sun.intensity, sun.castShadow] }; const hide1 = (o) => { kept.vis.push([o, o.visible]); o.visible = false; };
  board.children.forEach((o) => { if (o !== darkBoard) hide1(o); }); darkBoard.visible = true; [clouds, wakeA.mesh, wakeB.mesh, wakeF.mesh].forEach(hide1); me.traverse((o) => { if (o.material?.side === T3.BackSide) hide1(o); if (o.material?.emissiveIntensity) { kept.em.push([o.material, o.material.emissiveIntensity]); o.material.emissiveIntensity = .06; } });
  scene.fog = null; LIGHTS.forEach((l) => { l.color.set('#cfe2f7'); l.groundColor.set('#3c5a78'); l.intensity = 2.1; }); sun.intensity = 2.6; sun.color.set('#ffe9c8'); sun.castShadow = false; }
function undress() { if (!kept) return; kept.vis.forEach(([o, v]) => { o.visible = v; }); kept.em.reverse().forEach(([m, v]) => { m.emissiveIntensity = v; }); scene.fog = kept.fog; LIGHTS.forEach((l, i) => { l.color.copy(kept.hemi[i][0]); l.groundColor.copy(kept.hemi[i][1]); l.intensity = kept.hemi[i][2]; }); [sun.intensity, sun.castShadow] = [kept.sun[1], kept.sun[2]]; sun.color.copy(kept.sun[0]); darkBoard.visible = false; kept = null; }
const look = (a) => { seaW.look.value = a; sky2.visible = GW.mesh.visible = a > .002; };
"""
(B/'wave.js').write_text("// The big wave: sea, sky, foam, spray, wake, dark board. Built by pack.py; see README.md\nlet RISE = 1; // 0 flat sea, 1 the whole wave: WaveRide sets it\nconst WAVEKIT = (() => {\n"+o+w+"return { H0, GW, SP, WK, PO, seaW, sky2, glows, show, breakSpray, dress, undress, look, euler, frame };\n})();\n")
(B/'wave-ride.js').write_text(k)
