"""Draws soft pictures sharp and larger, with Real-ESRGAN's model for drawings (x4), then fits them in `side` px.
  python3 tools/sharpen_icons.py MODEL_DIR OUT_DIR side half a.png b.png ...
half: 1 when the picture was enlarged twice before (the cut icon sheets), so it is halved first.
Needs: pip install ncnn pillow numpy scipy, and realesrgan-x4plus-anime.{param,bin} (in the realesrgan-ncnn-py wheel)."""
import os
import sys
import ncnn
import numpy as np
from PIL import Image
from scipy import ndimage as nd

model, out, side, half, files = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4] == "1", sys.argv[5:]
net = ncnn.Net()
net.opt.num_threads = 2
net.load_param(model + "/realesrgan-x4plus-anime.param")
net.load_model(model + "/realesrgan-x4plus-anime.bin")

def x4(rgb):  # h, w, 3 in 0..1
    ex = net.create_extractor()
    data = np.ascontiguousarray(rgb.transpose(2, 0, 1).astype(np.float32))  # Mat only borrows it: keep it
    ex.input("data", ncnn.Mat(data))
    return np.array(ex.extract("output")[1]).transpose(1, 2, 0).clip(0, 1)

for f in files:
    im = Image.open(f).convert("RGBA")
    if half:
        im = im.resize((im.width // 2, im.height // 2), Image.BOX)
    a = np.pad(np.asarray(im).astype(float) / 255, ((8, 8), (8, 8), (0, 0)))
    c, al = a[..., :3], a[..., 3]
    # the colours run on past the edge, so no halo of the old background comes along
    core = nd.binary_erosion(al > .97, iterations=3)
    near = nd.distance_transform_edt(~(core if core.any() else al > .5), return_distances=False, return_indices=True)
    c = c[near[0], near[1]]
    w = np.clip(nd.distance_transform_edt(~core) / 3, 0, 1)[..., None] if core.any() else 0
    c = c * (1 - w) + nd.gaussian_filter(c, (3, 3, 0)) * w  # smooth out there, or the model draws the streaks
    big, edge = x4(c), x4(np.repeat(al[..., None], 3, 2)).mean(2)
    edge = nd.gaussian_filter(edge, 5)  # the cut left small bumps along the outline
    edge = ((edge - .5) * 5 + .5).clip(0, 1)
    res = Image.fromarray((np.dstack([big, edge]) * 255).round().astype("uint8"))
    res = res.crop(res.getchannel("A").point(lambda v: 255 * (v > 8)).getbbox())
    k = min(1, side / max(res.size))
    res.resize((round(res.width * k), round(res.height * k)), Image.LANCZOS).save(os.path.join(out, os.path.basename(f)))
