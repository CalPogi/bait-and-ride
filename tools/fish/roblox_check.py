"""Checks what roblox.py wrote against the design board.

  python roblox_check.py BOARD_DIR GLB_DIR [--fish a,b]

Reads each GLB back, moves its bones by the numbers of the rig file alone, skins it the way Roblox does,
and compares every corner with pose() of board/engine.js (needs node). Prints the largest gap in studs.
"""
import argparse, base64, io, json, math, os, re, struct, subprocess
import numpy as np
from PIL import Image
from roblox import CORNER, RIGS, roblox

HERE = os.path.dirname(os.path.abspath(__file__))
ENGINE = r"""
const fs = require('fs'), [board, engine] = process.argv.slice(1);
const code = fs.readFileSync(engine, 'utf8').replace(/^export /gm, '');
const { pose, swim, lids, gulp, gaze } = new Function(code + '\nreturn { pose, swim, lids, gulp, gaze };')();
const list = JSON.parse(fs.readFileSync(board + '/fish-core.json')).fish, files = {}, out = {};
Object.keys(list).forEach((name, i) => {
  const m = (files[list[name].file] ||= JSON.parse(fs.readFileSync(board + '/' + list[name].file)))[name], f = { ...m, name, seed: i * 7.3 + 1 };
  const times = [0, .7, 2.3, 5.1, 11.9, 33.3], best = (g) => { let a = 0, at = 0; for (let t = 0; t < 40; t += .05) { const q = g(t); if (q > a) { a = q; at = t; } } return at; };
  times.push(best((t) => lids(t, m.move.blink, f.seed)), best((t) => gulp(t, m.move.mouth, f.seed, m.move.rest)));  // eyes shut, mouth wide
  out[name] = times.map((t, k) => { const s = swim(t, m.move.glide), bend = k % 2 ? .06 : 0; return { t, s, bend, bones: pose(f, t, s, bend).map((q) => [...q]) }; });
});
process.stdout.write(JSON.stringify(out));
"""


def read_glb(path):
    raw = open(path, "rb").read()
    magic, version, size = struct.unpack_from("<4sII", raw)
    assert magic == b"glTF" and version == 2 and size == len(raw)
    n = struct.unpack_from("<I", raw, 12)[0]
    doc, blob = json.loads(raw[20:20 + n]), raw[28 + n:]

    def get(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        kind = {5126: "<f4", 5121: "u1", 5123: "<u2"}[a["componentType"]]
        wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        return np.frombuffer(blob, kind, a["count"] * wide, v["byteOffset"]).reshape(a["count"], wide)

    p = doc["meshes"][0]["primitives"][0]
    view = doc["bufferViews"][doc["images"][0]["bufferView"]]
    picture = Image.open(io.BytesIO(blob[view["byteOffset"]:view["byteOffset"] + view["byteLength"]]))
    skin = doc["skins"][0]
    return {**{k: get(i) for k, i in p["attributes"].items()}, "faces": get(p["indices"]).reshape(-1, 3), "picture": picture.size,
            "nodes": doc["nodes"], "joints": skin["joints"], "binds": get(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)}


def read_rig(path):
    text = open(path).read()
    text = text[text.index("freeze(") + 7:text.rindex(" :: any)")]
    text = re.sub(r"(\w+) = ", r'"\1": ', text)
    while True:  # innermost braces first: with keys an object, else a list
        new = re.sub(r"\{([^{}]*)\}", lambda m: ("\1%s\2" if re.match(r'\s*"\w+":', m[1]) else "\3%s\4") % m[1], text)
        if new == text:
            break
        text = new
    text = text.translate({1: "{", 2: "}", 3: "[", 4: "]"})
    return json.loads(re.sub(r",(\s*[}\]])", r"\1", text))


smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(max(0, min(1, (x - a) / (b - a))))
dice = lambda n: (lambda s: s - math.floor(s))(math.sin(n * 127.1 + 311.7) * 43758.5453)


def lids(t, gap, seed):
    n = math.floor(t / gap)
    at = (n + .15 + .5 * dice(n + seed)) * gap
    shut = lambda a: smooth(a, a + .08, t) * (1 - smooth(a + .12, a + .30, t))
    return max(shut(at), shut(at + .36) if dice(n * 3.7 + seed) < .2 else 0)


def gaze(t, seed):
    n = math.floor(t / 1.15)
    k = smooth(0, .12, t - n * 1.15)
    spot = lambda i: (0, 0) if dice(i + seed) < .3 else ((dice(i * 1.3 + seed) - .5) * 28, (dice(i * 2.1 + seed) - .5) * 22)
    a, b = spot(n - 1), spot(n)
    return a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k


def gulp(t, mouth, seed, rest):
    s = t + rest * dice(seed + 5)
    n = math.floor(s / rest)
    a = (n + .1 + .7 * dice(n * 1.9 + seed)) * rest
    return mouth[0] * smooth(a, a + .45, s) * (1 - smooth(a + .9, a + 1.5, s))


def turned(v):
    a = np.linalg.norm(v)
    if a < 1e-9:
        return np.eye(3)
    x, y, z = v / a
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + math.sin(a) * k + (1 - math.cos(a)) * k @ k


def motion(r, t, gone, pace, bend):
    """Each bone's own turn and slide away from rest, in fish axes: what the game sets as Bone.Transform."""
    m, seed = r["move"], r["seed"]
    beats, burst = 2 * math.pi * m["beat"] * gone, m.get("burst")
    easy = smooth(.65, 1.4, pace) if burst else 0
    power = burst[0] + (burst[1] - burst[0]) * easy if burst else min(1.2, .6 + .4 * pace)
    shut, wide, look = lids(t, m["blink"], seed), gulp(t, m["mouth"], seed, m["rest"]), gaze(t, seed)
    wave = lambda axis, deg, kb, kt, lag, rest=0: np.array(axis) * (rest + deg * (power if kb else 1) * math.sin(kb * beats + kt * gone - lag))
    for b in r["bones"]:
        v = sum((wave(*s) for s in b.get("swing", [])), np.zeros(3)) + np.array(b.get("live", [0, 0, 0]))
        v = v + np.array(b.get("trail", [0, 0, 0])) * (1 - easy)
        if b["name"].startswith("Eye"):
            v = v + [0, look[1], look[0]]
        v = np.radians(v) - [0, 0, bend * b.get("bend", 0)]
        p = sum((wave(*s) for s in b.get("slide", [])), np.zeros(3))
        p = p + np.array(b.get("fold", [0, 0, 0])) * shut + np.array(b.get("shut", [0, 0, 0])) * (1 - wide)
        yield b["name"], v, p


def main():
    a = argparse.ArgumentParser()
    a.add_argument("board"), a.add_argument("glbs"), a.add_argument("--fish", default="")
    a = a.parse_args()
    done = subprocess.run(["node", "-e", ENGINE, a.board, os.path.join(HERE, "board", "engine.js")], capture_output=True, text=True)
    assert done.returncode == 0, done.stderr
    truth, listed, groups, worst = json.loads(done.stdout), json.load(open(os.path.join(a.board, "fish-core.json")))["fish"], {}, []
    for name in (a.fish.split(",") if a.fish else listed):
        file = listed[name]["file"]
        groups.setdefault(file, None)
        groups[file] = groups[file] or json.load(open(os.path.join(a.board, file)))
        m, g, r = groups[file][name], read_glb(os.path.join(a.glbs, name + ".glb")), read_rig(os.path.join(RIGS, name + ".luau"))
        assert r["seed"] == round(r["seed"], 1) and g["picture"] == (1024, 1024)
        c = np.frombuffer(base64.b64decode(m["d"]), CORNER)
        rest = c["p"][:, :3] / 32767 * m["k"]
        pos, faces, nodes = g["POSITION"].astype(float), g["faces"], g["nodes"]
        # the bone tree: pure translations, parents first, bind matrices that undo them
        above = {k: i for i, n in enumerate(nodes) for k in n.get("children", [])}
        place, order = {}, g["joints"]
        for j in order:
            assert not {"rotation", "scale", "matrix"} & set(nodes[j]) and (j not in above or above[j] in place)
            place[j] = np.array(nodes[j].get("translation", [0, 0, 0])) + place.get(above.get(j), 0)
        assert nodes[order[0]]["name"] == "Root" and not place[order[0]].any()
        assert [nodes[j]["name"] for j in order[1:]] == [b["name"] for b in r["bones"]]
        for j, bind in zip(order, g["binds"]):
            assert np.allclose(bind[:3, :3], np.eye(3)) and np.allclose(bind[:3, 3], -place[j], atol=1e-5)
        weights = g["WEIGHTS_0"].astype(float) / 255
        assert np.allclose(weights.sum(1), 1) and not weights[g["JOINTS_0"] == 0].any()
        # faces still look the way their normals say, as on the board
        def agree(p, n):
            q = p[faces]
            return (np.einsum("ij,ij->i", np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]), n[faces].sum(1)) > 0).mean()
        front = agree(pos, g["NORMAL"]), agree(rest, c["n"][:, :3].astype(float))
        assert abs(front[0] - front[1]) < .002, front
        size = np.ptp(rest, 0).max()
        box = max(np.abs(rest.min(0) - r["box"][0]).max(), np.abs(rest.max(0) - r["box"][1]).max())
        gap = 0
        for shot in truth[name]:
            where = {order[0]: (np.eye(3), np.zeros(3))}
            byname = {nodes[j]["name"]: j for j in order}
            for bone, v, p in motion(r, shot["t"], *shot["s"], shot["bend"]):
                j = byname[bone]
                R, T = where[above[j]]
                where[j] = (R @ turned(roblox(v)), T + R @ (np.array(nodes[j].get("translation", [0, 0, 0])) + roblox(p)))
            Rs, Ts = np.array([where[j][0] for j in order]), np.array([where[j][1] - where[j][0] @ place[j] for j in order])
            J = g["JOINTS_0"]
            mine = np.einsum("vk,vkij,vj->vi", weights, Rs[J], pos) + np.einsum("vk,vki->vi", weights, Ts[J])
            M = np.array(shot["bones"]).reshape(-1, 4, 4).transpose(0, 2, 1)[c["b"]]
            theirs = np.einsum("vk,vkij,vj->vi", c["w"] / 255, M, np.c_[rest, np.ones(len(rest))])[:, :3]
            gap = max(gap, np.linalg.norm(mine - roblox(theirs), axis=1).max())
        worst.append((gap / size, gap, name, box, front[0], len(faces)))
        assert box < .03 * size, f"{name}: box is off by {box}"
    worst.sort(reverse=True)
    for rel, gap, name, box, front, n in worst[:6]:
        print(f"{name}: {gap:.5f} studs ({rel * 100:.4f}% of its length), box off {box:.4f}, {front * 100:.2f}% of faces agree with their normals")
    print(f"{len(worst)} fish, 8 moments each: largest gap {max(w[1] for w in worst):.5f} studs, {worst[0][0] * 100:.4f}% of the length; largest box gap {max(w[3] for w in worst):.4f}")


if __name__ == "__main__":
    main()
