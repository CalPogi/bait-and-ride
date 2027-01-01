"""Draws what whirlpool.luau wrote: OUT/whirlpool.png, ten moments of the "?". A rough stand-in for Roblox."""
import sys, numpy as np
from PIL import Image
out = sys.argv[1]; W, H = 300, 300
raw = np.fromfile(f"{out}/foam-white.bin", np.uint8)
thick, pale = raw[:512*256].reshape(512, 256)/255, raw[512*256:].reshape(512, 256)/255
eye = np.array([14.3, 27.6, -14]); to = np.array([0, 28., 0])
f = to-eye; f /= np.linalg.norm(f); r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); up = np.cross(r, f)
S = H/2/np.tan(np.radians(27))
def project(p):
    d = p-eye; z = d@f
    return W/2+(d@r)/z*S, H/2-(d@up)/z*S, z
sheets = []
for shot in range(1, 11):
    img = np.zeros((H, W, 3)); g = np.linspace(0, 1, H)[:, None]
    img[:] = (np.array([.10, .16, .32])*(1-g)+np.array([.03, .09, .22])*g)[:, None]
    layers = []
    for name in ("Core", "Whirlpool", "Ball"):
        t = np.loadtxt(f"{out}/{name}-{shot}.txt").reshape(-1, 3, 9)
        for a in t: layers.append((np.linalg.norm(a[:, :3].mean(0)-eye), name, a))
    for _, name, a in sorted(layers, key=lambda q: (-q[0])):
        x, y, z = project(a[:, :3])
        x0, x1, y0, y1 = int(max(0, x.min())), int(min(W-1, x.max()+1)), int(max(0, y.min())), int(min(H-1, y.max()+1))
        if x1 <= x0 or y1 <= y0: continue
        X, Y = np.meshgrid(np.arange(x0, x1+1), np.arange(y0, y1+1))
        det = (y[1]-y[2])*(x[0]-x[2])+(x[2]-x[1])*(y[0]-y[2])
        if abs(det) < 1e-6: continue
        b0 = ((y[1]-y[2])*(X-x[2])+(x[2]-x[1])*(Y-y[2]))/det; b1 = ((y[2]-y[0])*(X-x[2])+(x[0]-x[2])*(Y-y[2]))/det; b2 = 1-b0-b1
        m = (b0 >= 0) & (b1 >= 0) & (b2 >= 0)
        if not m.any(): continue
        q = b0[m][:, None]*a[0]+b1[m][:, None]*a[1]+b2[m][:, None]*a[2]
        if name == "Whirlpool":
            i, j = (q[:, 4] % 1*512).astype(int) % 512, (q[:, 3] % 1*256).astype(int) % 256
            al = thick[i, j]*q[:, 8]; v = pale[i, j][:, None]
            tex = np.array([150, 166, 186])/255+np.array([96, 75, 44])/255*v
            col = tex*q[:, 5:8]*1.1
        else:
            al = (.8 if name == "Ball" else .85)*q[:, 8]; col = q[:, 5:8]*(.8+.2*np.sin(q[:, 3:4]*40)*np.sin(q[:, 4:5]*30))
        img[Y[m], X[m]] = img[Y[m], X[m]]*(1-al[:, None])+np.clip(col, 0, 1)*al[:, None]
    for p in np.loadtxt(f"{out}/puffs-{shot}.txt").reshape(-1, 4):
        x, y, z = project(p[:3]); s = p[3]/z*S
        if not (0 < x < W and 0 < y < H) or s < .3: continue
        Y, X = np.ogrid[:H, :W]; a = np.clip(1-((X-x)**2+(Y-y)**2)/s**2, 0, 1)[..., None]*.7
        img = img*(1-a)+a
    sheets.append(img)
Image.fromarray((np.clip(np.vstack([np.hstack(sheets[:5]), np.hstack(sheets[5:])]), 0, 1)*255).astype(np.uint8)).save(f"{out}/whirlpool.png")
