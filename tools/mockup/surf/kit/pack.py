import re
s=open('/tmp/surf/ride-src.js').read(); w=open('/tmp/surf/wave.js').read(); wd=open('/tmp/surf/world.js').read()
def r(a,b,n=1):
    global s
    assert s.count(a)>=1,a; s=s.replace(a,b)
assert w.count("  return a.map((p, k) => [mix(p[0], b[k][0], t), mix(p[1], b[k][1], t) *")==1
w=w.replace("  return a.map((p, k) => [mix(p[0], b[k][0], t), mix(p[1], b[k][1], t) *","  return a.map((p, k) => [mix(p[0], b[k][0], t), RISE * mix(p[1], b[k][1], t) *").replace("const WAVE_H = 17;","const WAVE_H = 17;\nlet RISE = 1; // 0 flat sea, 1 the whole wave: WaveRide sets it",1)
open('wave.js','w').write(w); open('world.js','w').write(wd.replace("deepC: { value: 1 }","deepC: { value: 0 }"))
sim=s[:s.index('/*END SIM*/')]
sim=sim.replace("{ r: 60 + i * 9 + g * 46,","{ r: (this.r0 || 0) + 60 + i * 9 + g * 46,")
r("const kOf","const kOf")
defs=s[s.index("  const cam = new"):s.index("  let pose = POSES.ride")]
defs=re.sub(r"const cam = new T3\.PerspectiveCamera\([^)]*\), wave","const wave",defs).replace("sim = new SurfSim(3)","sim = new SurfSim(o.seed ?? 3)")
defs=re.sub(r"  for \(const o of \[bobber.*?o\.visible = false; ","  ",defs)
defs=defs.replace("board.add(shell);","board.add(shell); shell.visible = false;")
shots=s[s.index("  let shot = null, film = false; const SHOTS"):s.index("  function draw() {")].replace("let shot = null, film = false; ","")
at=s[s.index("  const at = (z, s)"):s.index(", txt = (n, v)")]+";\n"
d=s[s.index("  function draw() {"):s.index("    drawLine(lineEnds[0]")]
foam=s[s.index("  function foamStrip"):s.index("  // hold a side to lean")]
def q(a,b):
    global d
    assert d.count(a)==1,(d.count(a),a); d=d.replace(a,b)
q("function draw() {","function draw(rise, shot) {\n    RISE = Math.max(.02, rise); wave.mesh.visible = rise > .02; wave.mesh.scale.y = RISE; if (seaU.deepC) seaU.deepC.value = rise; const T = T0 + sim.t, join = ease(0, .9, sim.t);")
q(" puffN = 0; ringN = 0; rings.forEach((r) => { r.visible = false; });","")
q("wave.set(0, z - RD.home - sim.pull, t); seaU.t.value = t;","wave.set(sim.t < 2 ? -26 * (1 - rise) : 0, z - RD.home - sim.pull, T);")
q("    me.visible = board.visible = true;","    if (start && join < 1) P.lerp(V(start.x, Math.max(start.y, P.y * .3), z), 1 - join);\n    shell.visible = me.visible = board.visible = true;")
q("manual && !film ? 1 : film ? .3 : .16","sim.t < .02 ? 1 : .2")
q("wave.spray(reduce ? .5 : 1); wave.mist(1);","wave.spray(rise * (reduce ? .5 : 1)); wave.mist(ease(.4, 1, rise));")
q("if (!camP || manual && !film)","if (!camP)"); q("film ? .19 : .10",".14"); q("film ? .23 : .12",".17")
q("    puffs.count = puffN; puffs.instanceMatrix.needsUpdate = true;\n","")
q("cam.updateProjectionMatrix(); cam.position.copy(from);","if (start?.cam && join < 1) { from.lerp(V(start.cam.from.x, start.cam.from.y, start.cam.from.z - (sim.r - start.r)), 1 - join); to.lerp(V(start.cam.to.x, start.cam.to.y, start.cam.to.z - (sim.r - start.r)), 1 - join); cam.fov = mix(start.cam.fov, cam.fov, join); }\n    cam.updateProjectionMatrix(); cam.position.copy(from);")
d+="    drawLine(lineEnds[0], lineEnds[1], 0, from, 2.6); fishShade.visible = foamWake.mesh.visible = true;\n    return { t, pos: P, fish: lineEnds[1], air: !!A, tube: sim.inTube ? sim.tube : 0, lastTube: sim.last, coins: sim.coins, pop: sim.pop[sim.pop.length - 1], phase: sim.phase, down: down < 1.2 };\n  }\n"
out="// The wave ride as a drop-in for any stage that uses world.js. Built by pack.py from ride-src.js; see README.md\n"+sim+"function WaveRide(cam, o = {}) {\n  const reduce = !!o.reduce; let T0 = 0, start = null, camP = null, camT = null;\n"+defs+"  let pose = POSES.ride;\n"+at+shots+d+foam+"""
  const hide = () => { wave.mesh.visible = false; (wave.fog || []).forEach((m) => { m.visible = false; }); track.glow.mesh.visible = track.core.mesh.visible = foamWake.mesh.visible = fishShade.visible = shell.visible = line.mesh.visible = false; if (seaU.deepC) seaU.deepC.value = 0; };
  hide();
  return { sim, wave, draw, hide,
    begin(s) { start = s; T0 = s.T || 0; sim.reset(sim.seed); sim.r = sim.r0 = s.r; sim.next = s.tubeAt ?? 5.2; camP = camT = null; pose = POSES.ride; },
    step(steer, auto) { sim.step({ steer: steer || 0 }, !!auto); } };
}
"""
open('wave-ride.js','w').write(out)
