# python tools/sea/pack.py : writes the sea's pictures (game/src/client/Sea/Data/) from
# tools/studio-tests/water/data. The wave's skin comes from skin.py. Needs numpy, pillow, zstandard. Nothing is uploaded: the client draws the pictures when it joins.
import base64,glob,os,numpy as np,zstandard
from PIL import Image
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..');D=R+'/tools/studio-tests/water/data/';O=R+'/game/src/client/Sea/Data/'
def im(n,s=None,mode=None):
    a=Image.open(D+n)
    if mode:a=a.convert(mode)
    return np.asarray(a.resize((s,s),Image.LANCZOS) if s else a)
P={}
for l in '0123T':
    a=im(f'look{l}.png',512 if l in '3' else None).astype(int);a=np.clip((a+8)//16*16,0,255).astype('u1') # 16 shades are enough and pack to less than half
    P['look'+l]=np.moveaxis(a,-1,0).tobytes()
P['lookR']=np.clip((im('lookR.png').astype(int)+8)//16*16,0,255).astype('u1').tobytes()
for f in ('Ft','Bk','Lf','Rt','Up'):
    a=im(f'sky-{f}.png',384,'RGB').astype(int);d=np.diff(a,axis=1,prepend=0).astype('u1') # each pixel as the step from the one to its left
    P['sky'+f]=np.moveaxis(d,-1,0).tobytes()
P['puff']=im('puff.png').tobytes();P['wakeA']=im('wake.png').tobytes();P['wakeW']=im('wakew.png').tobytes()
for f in glob.glob(O+'*.luau'):os.remove(f)
total=0;parts={}
for k,v in P.items():
    b=base64.b64encode(zstandard.ZstdCompressor(level=19).compress(v)).decode();total+=len(b);parts[k]=len(b)
    for i,j in enumerate(range(0,len(b),190000)):open(f'{O}{k}_{i+1}.luau','w').write(f'-- made by tools/sea/pack.py\nreturn "{b[j:j+190000]}"\n')
print(parts,total)
