# Trim sheet tool. sheet.py guide <sea|nature> out.png   draws the layout ChatGPT repaints
#                  sheet.py snap  <sea|nature> raw.png out.png   finds the black dividers and moves each row into its slot
import sys
from PIL import Image,ImageDraw
import numpy as np
ROWS={'nature':[('rock',384,'#8d97a5'),('grass',192,'#7cbf3f'),('sand',128,'#f0d9a6'),('palm',128,'#5fae35'),('thatch',128,'#d3a24c'),('leaf',64,'#3f9a45')],
 'sea':[('coralpink',96,'#f27a9b'),('coralorange',96,'#f59a3c'),('coralviolet',96,'#a06be0'),('bone',96,'#f3ead6'),('crystal',128,'#9b5cf0'),('kraken',128,'#5a3f7d'),('brickwhite',96,'#f4efe4'),('brickred',96,'#d8433a'),('falls',128,'#7fdcf5'),('snow',64,'#eaf6ff')]}
def slots(k):
    y=0; r=[]
    for n,h,c in ROWS[k]: r.append((n,y,y+h,c)); y+=h
    assert y==1024; return r
if sys.argv[1]=='guide':
    im=Image.new('RGB',(1024,1024)); d=ImageDraw.Draw(im)
    for n,a,b,c in slots(sys.argv[2]):
        d.rectangle([0,a,1023,b-1],fill=c)
        if a: d.rectangle([0,a-4,1023,a+3],fill='#000000')
    im.save(sys.argv[3])
else:
    raw=Image.open(sys.argv[3]).convert('RGB').resize((1024,1024),Image.LANCZOS); A=np.asarray(raw).astype(float)
    dark=[y for y in range(12,1012) if A[y].mean()<62 and A[y].std()<45]; runs=[]
    for y in dark:
        if runs and y-runs[-1][-1]<6: runs[-1].append(y)
        else: runs.append([y])
    S=slots(sys.argv[2]); assert len(runs)==len(S)-1,[(r[0],r[-1]) for r in runs]
    top=[0]+[r[-1]+4 for r in runs]; bot=[r[0]-4 for r in runs]+[1024]; out=Image.new('RGB',(1024,1024))
    for (n,a,b,c),y0,y1 in zip(S,top,bot):
        x=np.asarray(raw.crop((0,y0,1024,y1)).resize((1024,b-a),Image.LANCZOS)).astype(float); m=64; w=np.linspace(0,1,m)[None,:,None]
        q=x[:,:1024-m].copy(); q[:,:m]=x[:,:m]*w+x[:,1024-m:]*(1-w)
        q=np.asarray(Image.fromarray(q.clip(0,255).astype('uint8')).resize((1024,b-a),Image.LANCZOS)).astype(float)
        if n=='rock': g=q.mean(2,keepdims=True); q=g+(q-g)*.5+np.array([6,4,-4])  # cliffs came out too blue for the painting
        out.paste(Image.fromarray(q.clip(0,255).astype('uint8')),(0,a))
    out.save(sys.argv[4]); print(list(zip([s[0] for s in S],top,bot)))
