"""Icon A, "Hooked a Mythic". `python a.py` previews at 384; `python a.py final` writes a.png at 1024."""
import sys
sys.path.insert(0, '/home/user/bait-and-ride/tools/gamepage')
from kit import *

FINAL = 'final' in sys.argv
OUT = '/tmp/w/icons/' + ('a.png' if FINAL else 'a_pre.png')
start(sun=(.8, -.35, .1), energy=3.0, ambient=.75, clouds=False)
sea(shallow="#1390c4", deep="#08549c", lines=.3, chop=.25)
w, spot = wave((-6, 46, -.5), math.pi - .42, height=34.3, long=170, foam=0, seed=5, dark="#06378f", mid="#0868c4", light="#14b4e4")

# one thick continuous foam lip: big overlapping mounds, smaller froth on them, short drips below
fr = random.Random(9)
blobs([(spot(x, .47) + V((fr.uniform(-.2, .2), fr.uniform(-.2, .2), fr.uniform(-.2, .3))), .9 + .25 * math.sin(x * 1.3)) for x in np.arange(-60, 60, .2)], "#d6f3ff", .3)
blobs([(spot(x, .47) + V((fr.uniform(-.5, .5), -.7, fr.uniform(-1.0, 1.1))), fr.uniform(.2, .55)) for x in np.arange(-60, 60, .12)], "#e8fbff", .3)
blobs([(spot(x, .488) + V((fr.uniform(-.2, .2), -.5, -fr.random() ** 2 * 3.2)), fr.uniform(.1, .4)) for x in np.arange(-60, 60, .25)], "#d6f3ff", .3)

# rider on the board, very big, lower left; rod in the left hand, the right arm thrown up
RT, S = -2.85, 1.85
at = V((-2.35, -2.5, -.1))
tilt = (.12, -.06)
BT = -1.95
board(at, turn=BT, tilt=tilt, scale=S)
feet = Matrix.Rotation(BT - RT, 3, "Z") @ V((0, 1, 0))
way = V((.52, -.12, .84)).normalized()
g, Rp, Lp = rider(at + V((0, 0, .36)), turn=RT, pose='tow', face='joy', tilt=tilt, scale=S,
                  L=(-1.05, 1.05, 2.2), R=(1.85, .1, 5.0), FL=tuple(feet * .95), FR=tuple(feet * -.85), toes=0, nod=.34, look=.02, twist=.05, lean=-.2)

# hat pushed back so the eyes show
for n, zz in (("hat", .62), ("band", .62)):
    o = D.objects[n]
    o.matrix_basis = Matrix.Translation((0, -.2, zz)) @ Matrix.Rotation(.38, 4, "X")
face = D.materials["face-joy"]
nt = face.node_tree
bs = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
nt.links.new(next(x for x in nt.nodes if x.type == "TEX_IMAGE").outputs[0], bs.inputs["Emission Color"])
bs.inputs["Emission Strength"].default_value = .5

# head raised a touch so the chin and smile clear the arms
h = D.objects["head"]
h.location.z += .28
C.view_layer.update()
# the fringe lifted off the eyes
for o in D.objects["head"].children:
    p = o.matrix_basis.translation
    if abs(p.y - .56) < .01:
        o.matrix_basis = Matrix.Translation((p.x, .52, .56)) @ o.matrix_basis.to_3x3().to_4x4()
C.view_layer.update()
# a soft warm lamp in front of the face, under the hat brim
hp = D.objects["head"].matrix_world.translation
lamp = link(D.objects.new("lamp", D.lights.new("lamp", "AREA")))
lamp.data.energy, lamp.data.size, lamp.data.color = 260, 3, (1, .93, .85)
lamp.location = hp + V((0, -6, -1.2))
lamp.rotation_euler = (hp - lamp.location).to_track_quat("-Z", "Y").to_euler()

# the Mythic
fpos = V((3.95, 0, 10.8))
f = fish('phoenix-fish', fpos, 9.8, turn=2.05, pitch=-.28, roll=-.05, curl=-.35, light=.45)
mouth = f.matrix_world @ f.pose.bones['JawXF'].head
tip = rod(Lp, way, mouth, bend=.55, length=2.75, scale=1.35)
line(tip, mouth + V((-.12, -.3, .42)), r=.095)
glow(fpos + V((.8, 3, .1)), 12.5, '#ffc23c', 1.0, power=1.5)
# fire ribbons streaming from the tail up and out of the frame
t = fpos + V((1.9, 1.6, -.2))
ribbon([t + V((-1, 0, -.3)), t + V((1.2, .3, -2.4)), t + V((3.4, .5, -2.5)), t + V((6.5, .5, .2))], 4.2, normal=(0, 1, 0))
ribbon([t + V((-1.5, .5, -1.0)), t + V((.2, .8, -3.6)), t + V((2.6, 1, -4.4)), t + V((6, 1, -3.4))], 2.2, normal=(0, 1, 0), name="r2")
ribbon([t + V((-.8, .7, 1.2)), t + V((.6, 1, 3.6)), t + V((2.4, 1, 4.6)), t + V((5.5, 1, 5.2))], 3.0, normal=(0, 1, 0), name="r3")
rnd = random.Random(4)
blobs([(t + V((rnd.uniform(-1, 5), rnd.uniform(0, 1), rnd.uniform(-4, 4))), rnd.uniform(.05, .13)) for _ in range(40)], "#ffd34a", 2.5)

# spray at the board
splash(at + V((-1.6, 1.4, -.8)), 2.6, count=70, way=(-1.5, .5, 0), seed=3, crown=True)
splash(at + V((.3, .6, -.9)), 1.8, count=40, seed=8, crown=True)

from bpy_extras.object_utils import world_to_camera_view as w2c
res = 1024 if FINAL else 384
shoot(OUT, res, res, (0, -30, 6.6), (-.1, 0, 6.55), 67, 40 if FINAL else 8)
for n, p in (("tip", tip), ("mouth", mouth), ("face", hp), ("Lp", Lp), ("Rp", Rp)):
    q = w2c(C.scene, C.scene.camera, p)
    print(n, round(q.x, 2), round(1 - q.y, 2))
