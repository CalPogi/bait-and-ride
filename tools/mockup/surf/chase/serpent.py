# Turns the game's own sea serpent (GLB + FishRigs luau) back into the fish board format the Fish class reads.
import base64, io, json, re, struct, sys
import numpy as np
from PIL import Image
repo, out = sys.argv[1], sys.argv[2]
b = open(f'{repo}/assets/art/models/fish/sea-serpent.glb', 'rb').read()
n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20+n]); blob = b[28+n:]
def acc(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]
    t = {5126: '<f4', 5121: 'u1', 5123: '<u2'}[a['componentType']]; w = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
    return np.frombuffer(blob, t, a['count']*w, v.get('byteOffset', 0)).reshape(a['count'], w)
pr = j['meshes'][0]['primitives'][0]; at = pr['attributes']
g = lambda p: np.stack([-p[:, 2], -p[:, 0], p[:, 1]], -1)  # glTF (-y, z, -x) back to fish axes
pos, nor, uv = g(acc(at['POSITION'])), g(acc(at['NORMAL'])), acc(at['TEXCOORD_0'])
jo, we = acc(at['JOINTS_0']).astype(int), acc(at['WEIGHTS_0'])
tri = acc(pr['indices']).ravel()
k = float(np.abs(pos).max())
c = np.zeros(len(pos), [('p', '<i2', 4), ('n', 'i1', 4), ('t', '<u2', 2), ('b', 'u1', 4), ('w', 'u1', 4)])
c['p'][:, :3] = np.round(pos/k*32767); c['n'][:, :3] = np.round(nor*127)
v = 1 - uv[:, 1]; lo = min(0.0, float(np.floor(min(uv[:, 0].min(), v.min())))); span = max(1.0, float(np.ceil(max(uv[:, 0].max(), v.max()))) - lo)
c['t'] = np.round((np.stack([uv[:, 0], v], -1) - lo)/span*65535)
c['b'] = np.maximum(jo - 1, 0); c['w'] = we
# the Lua table of the rig
src = open(f'{repo}/game/src/shared/Data/FishRigs/sea-serpent.luau').read()
src = src[src.index('table.freeze(')+len('table.freeze('):src.rindex('} :: any)')+1]
tok = re.findall(r'"[^"]*"|-?\d+\.?\d*(?:e-?\d+)?|[A-Za-z_]\w*|[{}=,]', src); i = 0
def val():
    global i
    t = tok[i]; i += 1
    if t == '{':
        d, l = {}, []
        while tok[i] != '}':
            if tok[i+1] == '=': key = tok[i]; i += 2; d[key] = val()
            else: l.append(val())
            if tok[i] == ',': i += 1
        i += 1
        return d if d else l
    if t[0] == '"': return t[1:-1]
    return float(t)
rig = val()
for bone in rig['bones']: bone.setdefault('parent', None); bone.setdefault('swing', []); bone.setdefault('slide', [])
data = {'k': k, 'uv': [lo, span], 'n': len(tri), 'd': base64.b64encode(c.tobytes()).decode(), 'i': base64.b64encode(tri.astype('<u2').tobytes()).decode(), 'move': rig['move'], 'bones': rig['bones'], 'box': rig['box']}
json.dump(data, open(f'{out}/serpent.json', 'w'), separators=(',', ':'))
img = j['bufferViews'][j['images'][0]['bufferView']]
Image.open(io.BytesIO(blob[img.get('byteOffset', 0):img.get('byteOffset', 0)+img['byteLength']])).save(f'{out}/sheet-sea-serpent.webp', quality=93)
print('verts', len(pos), 'tris', len(tri)//3, 'bones', len(rig['bones']), rig['box'], [b['name'] for b in rig['bones']])
