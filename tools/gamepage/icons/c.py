"""Icon C, "Something is behind you". `python c.py` previews at 384; `python c.py final` writes c.png at 1024."""
import sys
sys.path.insert(0, '/home/user/bait-and-ride/tools/gamepage')
from kit import *
from bpy_extras.object_utils import world_to_camera_view as w2c

FINAL = 'final' in sys.argv
OUT = '/tmp/w/icons/' + ('c.png' if FINAL else 'c_pre.png')
start(sun=(.8, -.25, .1), energy=3.0, ambient=.8, sky=("#1673e0", "#48b4ff", "#c9f1ff"), clouds=False)
sea(shallow="#18a8d0", deep="#0860a8", lines=.35, chop=.2)
w, spot = wave((-6, 40, -.5), math.pi, height=27, long=170, foam=0, seed=5, dark="#06378f", mid="#0868c4", light="#18bce8")
fr = random.Random(9)
blobs([(spot(x, .47) + V((fr.uniform(-.2, .2), fr.uniform(-.2, .2), fr.uniform(-.2, .3))), .9 + .25 * math.sin(x * 1.3)) for x in np.arange(-40, 40, .2)], "#d6f3ff", .3)
blobs([(spot(x, .47) + V((fr.uniform(-.5, .5), -.7, fr.uniform(-1.0, 1.1))), fr.uniform(.2, .55)) for x in np.arange(-40, 40, .12)], "#e8fbff", .3)

# the great white, huge, bursting out of the wave above the rider
spos = V((-.3, 9, 14.0))
f = fish("great-white", spos, 23, turn=math.pi - .5, pitch=-.2, roll=.05, light=.32)

# rider riding straight at the camera
S = 1.5
at = V((.9, -3, -.25))
tilt = (.2, -.06)
BT = math.pi + .5
feet = Matrix.Rotation(BT - math.pi, 3, 'Z') @ V((0, 1, 0))
board(at, turn=BT, tilt=tilt, scale=S)
g, Rp, Lp = rider(at + V((0, 0, .34)), turn=math.pi, pose='crouch', face='awe', tilt=tilt, scale=S,
                  L=(-2.5, .7, 4.25), R=(2.5, .7, 4.25), nod=.3, look=0, twist=0, lean=.04, hip=(0, -.2, 1.55), FL=tuple(feet * 1.0), FR=tuple(feet * -.9))
head = D.objects["head"]
head.location.z += .28
head.scale = (1.46,) * 3
for n in ("hat", "band"):
    D.objects[n].matrix_basis = Matrix.Translation((0, -.2, .68)) @ Matrix.Rotation(.42, 4, "X")
for o in head.children:
    p = o.matrix_basis.translation
    if abs(p.y - .56) < .01:
        o.matrix_basis = Matrix.Translation((p.x, .53, .56)) @ o.matrix_basis.to_3x3().to_4x4()
nt = D.materials["face-awe"].node_tree
bs = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
nt.links.new(next(x for x in nt.nodes if x.type == "TEX_IMAGE").outputs[0], bs.inputs["Emission Color"])
bs.inputs["Emission Strength"].default_value = .35
C.view_layer.update()

# water thrown up where the shark breaks out, and spray off the board
for x, z, r, s in [(-7.5, 1.0, 4.2, 1), (7.5, 1.0, 4.2, 2), (-3.5, .5, 3.0, 3), (3.5, .5, 3.0, 4)]:
    splash((x, 7, z), r, count=22, up=1.1, seed=s, crown=True)
splash(at + V((-2.6, 0, -.1)), 1.7, count=16, way=(-1.5, 1, 0), seed=7)
splash(at + V((2.6, 0, -.1)), 1.7, count=16, way=(1.5, 1, 0), seed=8)

res = 1024 if FINAL else 384
shoot(OUT, res, res, (0, -32, 4.6), (0, 0, 7.3), 70, 40 if FINAL else 8)
for n, p in (("head", head.matrix_world.translation), ("shark", f.matrix_world @ f.pose.bones['JawXF'].head), ("eyeL", f.matrix_world @ f.pose.bones['EyeL'].head)):
    q = w2c(C.scene, C.scene.camera, p)
    print(n, round(q.x, 2), round(1 - q.y, 2))
