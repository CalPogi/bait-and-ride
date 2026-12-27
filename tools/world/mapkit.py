"""The map's painted pieces, and the dark outline that goes round them. Shared by scene.py and outline.py."""
import pathlib

import bmesh
import bpy

D = bpy.data
PAINTED = pathlib.Path(__file__).resolve().parents[2] / "assets/art/models/painted"
# oldest first: a later file replaces the pieces it holds
FILES = "map fix-2026-12-20 tank-2026-12-21 cavepier-2026-12-21 deco-2026-12-21 fix-2026-12-21 stalls-2026-12-21 stalls2-2026-12-21 fix-2026-12-26 tank-2026-12-26 fix-2026-12-26b".split()
# outline colours, linear: a deep shade of what the sheet mostly holds
INK = {"W": (.040, .012, .006), "N": (.016, .024, .062), "S": (.026, .014, .050), "L": (.08, .03, .01)}
# floors, plants, corals and far scenery go without
NO_INK = ("Plaza", "MainPier", "PartyDeck", "FerryDock", "Terrace", "Summit", "Landing", "CavePath", "Isle", "Grass", "Bush", "Vines", "Flower", "Coral", "Buoy", "Far", "Whirlpool", "FishShadow", "Waterfall")
LEAFY = ("Palm", "Mangrove", "Planter", "KioskCave", "SurfShack", "TikiBar")  # their nature mesh is leaves or thatch


def has_ink(name):
    """name: a mesh such as RodShop_W."""
    return not name.startswith(NO_INK) and not (name.endswith("_N") and name.startswith(LEAFY))


def width(size):
    big = max(size)
    return .05 if big < 4 else .075 if big < 30 else .1


def load():
    """Every mesh of the map by name, the newest version of each, in map axes (x right, y back, z up)."""
    kit = {}
    for f in FILES:
        before = set(D.objects)
        bpy.ops.import_scene.gltf(filepath=str(PAINTED / f"{f}.glb"))
        for o in set(D.objects) - before:
            if o.type == "MESH":
                me = o.data
                me.transform(o.matrix_world)
                kit[o.name.split(".")[0]] = me
            D.objects.remove(o)
    return kit


def shell(me, wide):
    """Inside-out copy pushed out along the normals. Points are welded first, so corners stay closed."""
    b = bmesh.new()
    b.from_mesh(me)
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=.002)
    b.normal_update()
    move = {v: v.normal * wide * min(1.6, v.calc_shell_factor()) for v in b.verts}
    for v, d in move.items():
        v.co += d
    bmesh.ops.reverse_faces(b, faces=b.faces)
    m = D.meshes.new(me.name + "_ink")
    b.to_mesh(m)
    b.free()
    return m
