# Moves each painted row of a ChatGPT trim sheet into its exact slot, makes it tile, matches its colour.
# register.py raw.png out.png  (SRC rows measured on the raw sheet scaled to 1024)
import sys
from PIL import Image
import numpy as np
raw=Image.open(sys.argv[1]).convert('RGB').resize((1024,1024),Image.LANCZOS); A=np.asarray(raw).astype(float)
L=A.mean((1,2))
def snap(y,w=10):  # darkest row near y is the painted gap
    lo=max(0,y-w); return lo+int(np.argmin(L[lo:y+w]))
cuts=[0]+[snap(y) for y in (117,224,332,431,493,597,665,743)]+[881,1024]
SLOT=[(0,128),(128,256),(256,384),(384,512),(512,576),(576,704),(704,768),(768,832),(832,960),(960,1024)]
GOAL={0:(217,165,122),1:(186,122,90),2:(128,84,62),3:(170,155,146),5:(140,94,68)}  # sampled from the approved dock
out=np.zeros((1024,1024,3))
for i,(s0,s1) in enumerate(SLOT):
    a,b=cuts[i],cuts[i+1]; pad=3 if i<8 else 0
    band=raw.crop((0,a+pad,1024,b-pad if i<8 else b)); H=s1-s0
    if i==8:
        row=Image.new('RGB',(1024,H))
        for k in range(8): row.paste(band.crop((k*128,0,k*128+128,band.height)).resize((128,H),Image.LANCZOS),(k*128,0))
        x=np.asarray(row).astype(float)
    else:
        x=np.asarray(band.resize((1024,H),Image.LANCZOS)).astype(float)
        if i!=9:
            m=96 if i!=4 else 0
            if m:
                w=np.linspace(0,1,m)[None,:,None]; y=x[:,:1024-m].copy(); y[:,:m]=x[:,:m]*w+x[:,1024-m:]*(1-w)
                x=np.asarray(Image.fromarray(y.clip(0,255).astype('uint8')).resize((1024,H),Image.LANCZOS)).astype(float)
    if i in GOAL: med=np.median(x.reshape(-1,3),0); x=x+(np.array(GOAL[i])-med)*0.8  # shift, not scale: scaling turns highlights green
    out[s0:s1]=x
Image.fromarray(out.clip(0,255).astype('uint8')).save(sys.argv[2]); print(cuts)
