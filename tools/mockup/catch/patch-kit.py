# patch-kit.py wave-ride.js: the ride starts on the flat water of the drag and the wave comes in under it: one shot, the view never turns
import sys
p = sys.argv[1]; s = open(p).read()
for a, b in [('at = (z, s) => GW.at(z, kAt(z - GW.z, s))', 'at = (z, s) => GW.at(z, RD.lead(z, s, kAt(z - GW.z, s)))'), (', k = kAt(q, s), up', ', k = RD.lead(z, s, kAt(q, s)), up'),
  ('join = ease(0, .9, t)', 'join = ease(0, start?.join ?? .9, t)'), ('if (start && join < 1) off.set', 'if (start && !start.flat && join < 1) off.set'), ('t < .02 ? 1 : .2)', 't < .02 && !start?.pose ? 1 : .2 * ease(-.1, 1, t))'), ('camP = camT = null; pose = PO.carve;', 'camP = camT = null; pose = s.pose || PO.carve;'),
  ('H.push({ z: c.z, x: c.x, y: c.y,', 'H.push({ z: c.z, k: RD.lead(-h[0], h[1], kAt(-h[0] - GW.z, h[1])),'),
  ('sp = RD.speed * (down ? .55 : 1)', 'sp = RD.speed * (down ? .55 : 1) * RD.ramp(t)'), ('.lerp(camU, .6)', '.lerp(camU, .22)'), ('.lerp(n, .32 * (1 - air))', '.lerp(n, .22 * (1 - air))'), ('wave.set(-26 * (1 - rise),', 'wave.set(RD.ox(T),'),
  ('const h = sim.hist[L - 1 - i], c =', 'const h = sim.hist[L - 1 - i]; if (!h[2] && sim.hist[L - 1][2]) break; const c =')]: # after a landing the trail starts anew: no white streaks across the jump
    assert s.count(a) == 1, (s.count(a), a); s = s.replace(a, b)
open(p, 'w').write(s)
