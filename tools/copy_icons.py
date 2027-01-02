"""Copies an icon off an approved screen: draws that bit 4x larger and sharp (Real-ESRGAN, see sharpen_icons.py),
then takes the flat ground round the icon away.
  python3 tools/copy_icons.py MODEL_DIR SCREENS_DIR OUT_DIR name:screen.png:x0,y0,x1,y1[:tolerance or circle] ..."""
import sys

import ncnn
import numpy as np
from PIL import Image
from scipy import ndimage as nd

model, screens, out, jobs = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
net = ncnn.Net()
net.opt.num_threads = 2
net.load_param(model + "/realesrgan-x4plus-anime.param")
net.load_model(model + "/realesrgan-x4plus-anime.bin")
for job in jobs:
    name, screen, box, *more = job.split(":")
    im = Image.open(f"{screens}/{screen}").convert("RGB").crop(tuple(map(int, box.split(","))))
    data = np.ascontiguousarray((np.asarray(im) / 255).transpose(2, 0, 1).astype(np.float32))
    ex = net.create_extractor()
    ex.input("data", ncnn.Mat(data))
    c = np.array(ex.extract("output")[1]).transpose(1, 2, 0).clip(0, 1)
    # the ground runs from top to bottom: each row's colour is that of its two ends
    ends = np.concatenate([c[:, :10], c[:, -10:]], 1)
    ground = nd.gaussian_filter1d(np.median(ends, 1), 8, axis=0)[:, None]
    near = np.abs(c - ground).max(2) < float(more[0] if more and more[0] != "circle" else 0.16)
    lab, _ = nd.label(near)
    border = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    solid = ~np.isin(lab, border[border > 0])
    if more and more[0] == "circle":  # a round icon across two grounds: the box fits it exactly
        y, x = np.mgrid[: c.shape[0], : c.shape[1]]
        solid = np.hypot((x + 0.5) / c.shape[1] - 0.5, (y + 0.5) / c.shape[0] - 0.5) < 0.5
    lab, n = nd.label(nd.binary_opening(solid, iterations=3))
    size = nd.sum(solid, lab, range(1, n + 1))
    solid = np.isin(lab, 1 + np.flatnonzero(size > 0.04 * size.max()))
    solid = nd.binary_erosion(solid, iterations=2)
    core = nd.binary_erosion(solid, iterations=3)
    i, j = nd.distance_transform_edt(~core, return_distances=False, return_indices=True)
    a = ((nd.gaussian_filter(solid.astype(float), 2) - 0.5) * 2.2 + 0.5).clip(0, 1)
    res = Image.fromarray((np.dstack([c[i, j], a]) * 255).round().astype("uint8"))
    res.crop(res.getchannel("A").point(lambda v: 255 * (v > 8)).getbbox()).save(f"{out}/{name}.png")
