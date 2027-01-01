"""python render.py NAME[,NAME] [--size 1024] [--out DIR] [--yaw D] [--turn] [--sheet FILE]: draws pets (and eggs) from pets_*.py and eggs.py.
--turn also draws it from the side and the back. --sheet puts all pictures side by side on sea blue."""
import argparse
import glob
import importlib
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from petkit import F, V, mix, step, turn

ALL = {}
for f in sorted(glob.glob(HERE + "/pets_*.py") + glob.glob(HERE + "/eggs.py")):
    ALL.update(importlib.import_module(os.path.basename(f)[:-3]).BUILD)


def rows(job):
    """Trace a band of the picture: colour, depth, group and hit."""
    name, yaw, size, y0, y1 = job
    pet = ALL[name]()
    cam = turn(y=0, x=pet.pitch).T @ turn(y=yaw if yaw is not None else pet.yaw).T
    cam = (turn(y=yaw if yaw is not None else pet.yaw) @ np.eye(3)).astype(F)
    tilt = turn(x=pet.pitch).astype(F)
    M = (tilt @ cam).astype(F)  # world to view
    s = pet.view / size
    yy, xx = np.mgrid[y0:y1, 0:size].astype(F)
    vx, vy = (xx + .5 - size / 2) * s, -(yy + .5 - size / 2) * s
    far = 9.0  # a mild perspective
    eye = V(0, 0, far)
    d = np.stack([vx, vy, np.full_like(vx, -far)], -1).reshape(-1, 3)
    d /= np.linalg.norm(d, axis=-1, keepdims=True)
    o_w, d_w = eye @ M + pet.middle, d @ M
    t = np.full(len(d), far - 2.4, F)
    live = np.arange(len(d))
    hit = np.zeros(len(d), bool)
    eps = s * .35
    for i in range(110):
        p = o_w + d_w[live] * t[live, None]
        e = pet.far(p)
        t[live] += e * .92
        done = e < eps
        hit[live[done]] = True
        live = live[~done & (t[live] < far + 2.4)]
        if not len(live):
            break
    n_px = len(d)
    out = np.zeros((n_px, 3), F)
    who = np.full(n_px, -1, np.int16)
    nz = np.zeros((n_px, 3), F)
    h = np.nonzero(hit)[0]
    if len(h):
        p = o_w + d_w[h] * t[h, None]
        k = max(s, .004)
        K = np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1]], F)
        n = sum(a * pet.far(p + a * k)[:, None] for a in K)
        n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
        _, w = pet.far(p, True)
        c, gloss, glow, sh = pet.look(p, n, w)
        occ = np.zeros(len(h), F)
        for j, a in enumerate((.05, .12, .25, .42)):
            occ += np.clip(a - pet.far(p + n * a), 0, None) / a * (.5, .35, .25, .2)[j]
        occ = np.clip(1 - occ * .75, 0, 1)
        nv = n @ M.T
        L = V(*pet.light) / np.linalg.norm(pet.light)
        lam = nv @ L
        lit = step(-.45, .55, lam) * (.55 + .45 * occ)
        soft = mix(sh, c, lit)
        # the top catches more light, warm and bright
        soft = soft + (1 - soft) * (step(.45, 1, lam) * .20 * occ)[:, None]
        H = L + V(0, 0, 1)
        H /= np.linalg.norm(H)
        spec = np.clip(nv @ H, 0, 1)
        soft = mix(soft, np.ones(3, F), gloss * (step(.955, .985, spec) * .75 + step(.8, 1, spec) * .18))
        edge = 1 - np.clip(nv[:, 2], 0, 1)  # light round the rim, on the side away from the lamp
        soft = soft + (1 - soft) * (step(.55, .95, edge) * step(.1, -.5, nv[:, 0] * L[0] + nv[:, 1] * L[1]) * .22)[:, None]
        out[h] = mix(soft, c, glow)
        who[h], nz[h] = w, nv
    return out.reshape(y1 - y0, size, 3), who.reshape(y1 - y0, size), t.reshape(y1 - y0, size), nz.reshape(y1 - y0, size, 3)


def picture(name, size=1024, yaw=None, pool=None, sticker=False):
    S = size * 2
    jobs = [(name, yaw, S, a, min(a + 64, S)) for a in range(0, S, 64)]
    got = (pool.map if pool else lambda f, j: list(map(f, j)))(rows, jobs)
    c, who, t, _ = (np.concatenate(g) for g in zip(*got))
    pet = ALL[name]()
    solid = who >= 0
    u = S / 1000  # one unit of line
    edge = np.zeros(solid.shape, bool)
    z = np.where(solid, t, 99)
    for ax in (0, 1):
        a, b = np.roll(who, 1, ax), np.roll(z, 1, ax)
        edge |= ((a != who) | (np.abs(b - z) > .11)) & solid & np.roll(solid, 1, ax)
    line = ndimage.distance_transform_edt(~edge) if edge.any() else np.full(edge.shape, 99.)
    inner = np.clip(4.2 * u - line + .5, 0, 1)
    c = mix(c, pet.ink, inner * solid)
    out = ndimage.distance_transform_edt(~solid)
    c = np.where(solid[..., None], c, pet.ink)
    alpha = np.clip(9 * u - out + .5, 0, 1)
    if sticker:
        white = np.clip(21 * u - out + .5, 0, 1)
        c = mix(np.ones(3, F), c, alpha)
        alpha = white
    im = np.dstack([np.clip(c, 0, 1) * alpha[..., None], alpha])
    im = im.reshape(size, 2, size, 2, 4).mean((1, 3))
    im[..., :3] /= np.maximum(im[..., 3:], 1e-4)
    return Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8), "RGBA")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("names")
    ap.add_argument("--size", type=int, default=320)
    ap.add_argument("--out", default="/tmp/pets")
    ap.add_argument("--yaw", type=float)
    ap.add_argument("--turn", action="store_true")
    ap.add_argument("--sheet")
    ap.add_argument("--jobs", type=int, default=os.cpu_count())
    o = ap.parse_args()
    os.makedirs(o.out, exist_ok=True)
    names = list(ALL) if o.names == "all" else o.names.split(",")
    pics = []
    with Pool(o.jobs) as pool:
        for n in names:
            im = picture(n, o.size, o.yaw, pool)
            im.save(f"{o.out}/{n}.png")
            pics.append(im)
            if o.turn:
                base = ALL[n]().yaw
                pics += [picture(n, o.size, base + a, pool) for a in (-70, 180)]
    if o.sheet:
        k = min(len(pics), 6)
        W = Image.new("RGB", (k * o.size, -(-len(pics) // k) * o.size), "#2a7fa8")
        for i, im in enumerate(pics):
            W.paste(im, (i % k * o.size, i // k * o.size), im)
        W.save(o.sheet)
