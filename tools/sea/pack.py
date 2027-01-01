# python tools/sea/pack.py : writes the sea's pictures (game/src/client/Sea/Data/) and the wave's skin (game/src/shared/Data/WaveSkin.luau)
# from tools/studio-tests/water/data. Needs numpy, pillow, zstandard. Nothing is uploaded: the client draws the pictures when it joins.
import base64,glob,gzip,json,os,numpy as np,zstandard
from PIL import Image
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..');D=R+'/tools/studio-tests/water/data/';O=R+'/game/src/client/Sea/Data/'
def im(n,s=None,mode=None):
    a=Image.open(D+n)
    if mode:a=a.convert(mode)
    return np.asarray(a.resize((s,s),Image.LANCZOS) if s else a)
P={}
for l in '0C123T':
    a=im(f'look{l}.png',512 if l in 'C3' else None).astype(int);a=np.clip((a+8)//16*16,0,255).astype('u1') # 16 shades are enough and pack to less than half
    P['look'+l]=np.moveaxis(a,-1,0).tobytes()
for f in ('Ft','Bk','Lf','Rt','Up'):
    a=im(f'sky-{f}.png',384,'RGB').astype(int);d=np.diff(a,axis=1,prepend=0).astype('u1') # each pixel as the step from the one to its left
    P['sky'+f]=np.moveaxis(d,-1,0).tobytes()
P['puff']=im('puff.png').tobytes();P['wakeA']=im('wake.png').tobytes();P['wakeW']=im('wakew.png').tobytes()
for f in glob.glob(O+'*.luau'):os.remove(f)
total=0;parts={}
for k,v in P.items():
    b=base64.b64encode(zstandard.ZstdCompressor(level=19).compress(v)).decode();total+=len(b);parts[k]=len(b)
    for i,j in enumerate(range(0,len(b),190000)):open(f'{O}{k}_{i+1}.luau','w').write(f'-- made by tools/sea/pack.py\nreturn "{b[j:j+190000]}"\n')
s=json.load(gzip.open(D+'sheets-light.json.gz','rt'))['G'];f=lambda a:'{ '+', '.join('%g'%round(x,4) for x in a)+' }'
n=lambda i:f([p[i] for p in s['V']])
open(R+'/game/src/shared/Data/WaveSkin.luau','w').write('-- made by tools/sea/pack.py: the big wave as a grid. Q: along the crest (studs, + is where it has broken); K: 0 to 8 up the back, 8 to 16 from the lip\n-- down the open face; FLAT: fixed distance from the crest, or 1e9 on the wave. X, Y: for a wave of height 1. FOAM: 0 to 1. All by rows of K.\n-- stylua: ignore\nreturn {\n\tQ = %s,\n\tK = %s,\n\tFLAT = %s,\n\tX = %s,\n\tY = %s,\n\tFOAM = %s,\n}\n'%(f(s['QS']),f([k[0] for k in s['KS']]),f([1e9 if k[1] is None else k[1] for k in s['KS']]).replace('1e+09','1e9'),n(0),n(1),n(2)))
print(parts,total)
