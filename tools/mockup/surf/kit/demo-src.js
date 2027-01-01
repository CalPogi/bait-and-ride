const from = V(), to = V();
for (const o of [bobber, still, night, dome, shafts, bobTrail.mesh, wakeA.mesh, wakeB.mesh, wakeF.mesh, water, halo, rays]) o.visible = false;
const R = new T3.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); R.setSize(innerWidth, innerHeight); document.body.append(R.domElement);
const cam = new T3.PerspectiveCamera(60, innerWidth / innerHeight, .3, 9000), ride = WaveRide(cam);
ride.begin({ r: 200, T: 30, x: 6, y: .2, cam: { from: V(6, 9, -184), to: V(6, 4, -220), fov: 55 } });
window.run = (t, shot) => { let n; while (ride.sim.t < t - 1e-6) { ride.step(0, true); const last = ride.sim.t >= t - 1.2; puffN = 0; ringN = 0; if (last) n = ride.draw(ease(0, 1.6, ride.sim.t), shot); } puffs.count = puffN; puffs.instanceMatrix.needsUpdate = true; R.render(scene, cam); return JSON.stringify({ t, tube: n.tube, coins: n.coins, air: n.air, pos: n.pos, phase: n.phase, jump: ride.sim.pop }); };
