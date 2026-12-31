"""Icon B, "Look what I caught!". `python b.py` previews at 384; `python b.py final` writes b.png at 1024."""
import sys
sys.path.insert(0, '/home/user/bait-and-ride/tools/gamepage')
import kit
from kit import *

FINAL = 'final' in sys.argv
OUT = '/tmp/w/icons/' + ('b.png' if FINAL else 'b_pre.png')

# longer arms for this picture, so the fish is carried well clear of the hat
_box, _bend = kit.box, kit._bend
kit.box = lambda w, d, h, *a, **k: _box(w, d, 2.15 if h == 1.12 and w in (.8, .7) else h, *a, **k)
kit._bend = lambda a, b, l1, l2, way: _bend(a, b, 1.95, 2.0, way) if l1 == .95 else _bend(a, b, l1, l2, way)

start(sun=(.85, -.3, .1), energy=2.8, ambient=.85, sky=("#0a3f9e", "#0c62c8", "#27a0e8"), clouds=False)
g, Rp, Lp = rider((0, 0, 0), turn=math.pi, pose='hold', face='joy', L=(-1.58, 1.75, 7.55), R=(1.64, 1.75, 7.55), nod=.02, lean=0)
head = D.objects["head"]
head.location.z += .26
head.scale = (1.52,) * 3
for n in ("hat", "band"):
    D.objects[n].matrix_basis = Matrix.Translation((0, -.2, .66)) @ Matrix.Rotation(.24, 4, "X")
for o in head.children:
    p = o.matrix_basis.translation
    if abs(p.y - .56) < .01:
        o.matrix_basis = Matrix.Translation((p.x, .53, .55)) @ o.matrix_basis.to_3x3().to_4x4()
nt = D.materials["face-joy"].node_tree
bs = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
nt.links.new(next(x for x in nt.nodes if x.type == "TEX_IMAGE").outputs[0], bs.inputs["Emission Color"])
bs.inputs["Emission Strength"].default_value = .25
C.view_layer.update()
print("palms", [round(v, 2) for v in Rp], [round(v, 2) for v in Lp])

fpos = V((.1, -1.9, 8.88))
f = fish('clownfish', fpos, 6.0, turn=math.pi - .32, pitch=.06, roll=.08, light=.3)

# big cupped hands under the belly, so the fish is clearly carried
for p, k in ((Lp, -1), (Rp, 1)):  # k: towards the middle
    for off, size, lean_ in (((.14 * k, 0, .2), (1.0, .95, .85), .5), ((.52 * k, -.2, .58), (.46, .6, .72), .7)):
        h = box(*size, .24, mat("skin", SKIN))
        h.matrix_world = Matrix.Translation(p + V(off)) @ Matrix.Rotation(lean_ * k, 4, "Y")
        inked(h, .05)

# golden sun rays: painted crisp, so the gold never muddies the blue
n = 1024
y, x = np.mgrid[-1:1:n * 1j, -1:1:n * 1j]
r = np.hypot(x, y)
col = lambda stops: np.stack([np.interp(r, [s for s, _ in stops], [int(c[i:i + 2], 16) for _, c in stops]) for i in (0, 2, 4)], -1)
ray = col([(0, "fffbd0"), (.16, "ffee80"), (.34, "ffce2c"), (.55, "ffb414"), (1, "f59a0a")])
gap = col([(0, "fffbd0"), (.16, "ffe25a"), (.34, "2f9ae8"), (.55, "1168cc"), (1, "083c94")])
w = np.clip(np.sin(np.arctan2(y, x) * 12) * 7 + .5, 0, 1)[..., None]
im = Image.fromarray((gap + (ray - gap) * w).clip(0, 255).astype(np.uint8)).convert("RGBA")
card(im, (0, 8, 7.7), 17, 17, "sunburst")


def drop(p, r, m):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=r)
    o = C.object
    for v in o.data.vertices:
        if v.co.z > 0:
            k = v.co.z / r
            v.co.x *= 1 - .85 * k
            v.co.y *= 1 - .85 * k
            v.co.z *= 1 + 1.3 * k
    o.data.materials.append(m)
    o.location = p
    inked(o, r * .2)


water = mat("drop", "#9fe8ff", rough=.15, glow=.45)
for p, r in [((-2.25, -1.0, 6.0), .17), ((2.3, -1.0, 5.7), .2), ((-1.35, -1.7, 5.95), .12), ((1.45, -1.7, 6.2), .13), ((-2.65, -.5, 7.7), .13), ((2.7, -.5, 8.3), .15), ((2.05, -1, 4.55), .11), ((-2.1, -1, 4.8), .1)]:
    drop(p, r, water)

res = 1024 if FINAL else 384
shoot(OUT, res, res, (0, -26, 2.2), (0, 0, 7.5), 123, 40 if FINAL else 8)
