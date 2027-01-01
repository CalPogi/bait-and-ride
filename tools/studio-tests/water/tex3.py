# python tex3.py [OUTDIR] : look{0,C,1,2,3,T}.png, the water's pictures (after the film's shader in approved-sea/wave.js; replaces tex2.py).
# Two bytes a pixel: shade (0 navy .. 255 white foam) and alpha. U runs up the wave, V along it. 0 and C cover 160 studs and share their ripples,
# so that green water goes over into navy without a seam; the others cover 80.
import numpy as np,os,sys
from PIL import Image
D=os.path.dirname(os.path.abspath(__file__));out=sys.argv[1] if len(sys.argv)>1 else D+'/data'
src=open(D+'/tex.py').read();exec(src[:src.index('def foam(')]) # noise, cells, ss
Y,X=np.mgrid[0:N,0:N]
def warp(a,amt,s):
    u=((noise(5,5,4,s)-.5)*amt*N).astype(int);v=((noise(5,5,4,s+1)-.5)*amt*N).astype(int);return a[(Y+v)%N,(X+u)%N]
rank=lambda a:np.argsort(np.argsort(a,axis=None,kind='stable')).reshape(a.shape)/a.size
ridge=lambda a:1-np.abs(a*2-1)*2
# ripples: thin bright crests, long over U, a few big ones carry many small. h: 2 for a picture of 160 studs, 1 for 80
def ripples(h,s=61):
    r=.10*ridge(warp(noise(15*h,37*h,3,s),.03,s+1))+.42*ridge(warp(noise(38*h,100*h,2,s+4),.012,s+5))+.58*ridge(noise(70*h,170*h,1,s+2))+.42*noise(3*h,5*h,3,s+3)
    return ss(.40,.95,rank(r))
tear=rank(noise(60,90,3,37)+.6*noise(140,200,1,38))
# lace: torn lines between rounded holes, in patches with ragged edges
def lace(cx,cy,s,w,thick):
    e=cells(cx,cy,s,w)+.30*(tear-.5);return ss(-.04,.05,thick*(.25+.75*ss(.2,.8,noise(11,13,3,s+6)))-e)
# broken streaks
def torn(cx,cy,cover,s,w=.10):
    l=ridge(warp(noise(cx,cy,5,s+1),w,s+5));f=warp(noise(cx*4,cy*4,4,s+2),w*.5,s+7);h=np.clip(cells(cx*3,cy*3,s+3,.05),0,1)
    r=rank(rank(noise(3,3,3,s))*.55+rank(l)*.75+rank(f)*.55-.35*ss(.25,.8,h));return ss(1-cover-.018,1-cover+.03,r)*np.clip(.55+.45*(r-(1-cover))/max(cover,.02)+.35*(rank(f)-.5),.35,1)
def save(n,bright,foam,dark,foamA):
    d=dark*(1-bright);f=foam*foamA;a=np.maximum(d,f);c=f/np.maximum(f,d+.02)*(.84+.16*noise(50,50,2,40))*(f>.02)
    Image.fromarray((np.clip(np.stack([c,a],-1),0,1)*255).astype('uint8'),'LA').save(f'{out}/look{n}.png');print(n,'foam',(f>.3).mean().round(3),'dark',d.mean().round(2))
where=rank(warp(noise(4,6,5,31),.12,32));patch=ss(.40,.74,where+.18*(tear-.5))
f=np.maximum(lace(13,22,41,.06,.27)*np.minimum(1,patch*1.6),.75*lace(30,48,51,.04,.24)*ss(.50,.80,where+.15*(rank(noise(13,19,3,35))-.5)))
f*=.50+.50*ss(.10,.55,rank(noise(48,80,3,39)))
W=ripples(2);save('0',W,f,.76,.92);save('C',W,f*.7,.86,.8)
S=ripples(1);save('1',S,torn(7,8,.12,25),.84,.72);save('2',S,torn(7,8,.30,35),.75,.8);save('3',S,torn(7,8,.68,45),.5,.9)
# the tube's wall: navy, drawn into long thin streaks up the wall
L=ss(.50,1,rank(.42*ridge(warp(noise(18,60,3,71),.09,72))+.45*ridge(warp(noise(34,130,2,73),.05,75))+.55*noise(5,7,4,74)));save('T',L,torn(5,14,.08,55,.16),.42,.45)
