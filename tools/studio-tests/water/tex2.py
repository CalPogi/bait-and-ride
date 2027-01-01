# the lighter version's water pictures: two bytes a pixel, shade (0 navy .. 255 white foam) and alpha. U runs up the wave, V along it. One tile = 80 studs.
import numpy as np,re,os,sys
from PIL import Image
out=sys.argv[1] if len(sys.argv)>1 else 'data'
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'tex.py')).read()
exec(src[:src.index('def foam(')]) # noise, cells, ss
Y,X=np.mgrid[0:N,0:N]
def warp(a,amt,s):
    u=((noise(4,4,4,s)-.5)*amt*N).astype(int);v=((noise(4,4,4,s+1)-.5)*amt*N).astype(int);return a[(Y+v)%N,(X+u)%N]
rank=lambda a:np.argsort(np.argsort(a,axis=None,kind='stable')).reshape(a.shape)/a.size
ridge=lambda a:1-np.abs(a*2-1)*2
def torn(cx,cy,cover,s,w=.10):
    # broken streaks: big patches, pulled long, eaten by fine noise and round holes at the edges
    p=noise(3,3,3,s);l=ridge(warp(noise(cx,cy,5,s+1),w,s+5));f=warp(noise(cx*4,cy*4,4,s+2),w*.5,s+7)
    h=np.clip(cells(cx*3,cy*3,s+3,.05),0,1)
    r=rank(rank(p)*.55+rank(l)*.75+rank(f)*.55-.35*ss(.25,.8,h));k=ss(1-cover-.018,1-cover+.03,r)
    return k,np.clip(.55+.45*(r-(1-cover))/max(cover,.02)+.35*(rank(f)-.5),.35,1)
# glints: short, wide flecks of light between dark ripples
g=rank(ridge(warp(noise(34,72,4,61),.03,62))*.7+noise(90,130,2,63)*.5+noise(5,7,3,64)*.55)
glint=ss(.58,.70,g)*(.35+.65*ss(.30,.45,rank(noise(150,210,2,66)+.5*noise(60,90,2,67)))) # broken into sparks close up
brush=ss(.25,1.05,rank(noise(4,22,5,81)+.7*warp(noise(9,60,4,82),.03,83))) # dark strokes on the green
def save(n,cover,cx,cy,s,fleck,foamA):
    k,sh=torn(cx,cy,cover,s);a=np.maximum(k*foamA,brush*.38 if n=='C' else (1-glint)*fleck);c=sh*k
    Image.fromarray((np.stack([c,a],-1)*255).astype('uint8'),'LA').save(f'{out}/look{n}.png');print(n,'foam',round(k.mean(),2),'dark',round((1-glint).mean(),2))
save('0',.025,7,9,5,.93,.5);save('C',.05,9,5,15,0,.45);save('1',.12,7,8,25,.85,.72);save('2',.30,7,8,35,.7,.8);save('3',.68,7,8,45,.5,.9);save('T',.50,15,3,55,.4,.55)
