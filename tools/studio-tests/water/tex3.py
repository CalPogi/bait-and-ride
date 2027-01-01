# python tex3.py [OUTDIR] : look{0,1,2,3,T,R}.png, the water's pictures (after the film's shader in approved-sea/wave.js; replaces tex2.py).
# Two bytes a pixel: shade (0 navy .. 255 white foam) and alpha. U runs up the wave, V along it. Each covers 80 studs.
import numpy as np,os,sys
from PIL import Image
D=os.path.dirname(os.path.abspath(__file__));out=sys.argv[1] if len(sys.argv)>1 else D+'/data'
src=open(D+'/tex.py').read();exec(src[:src.index('def foam(')]) # noise, cells, ss
Y,X=np.mgrid[0:N,0:N]
def warp(a,amt,s):
    u=((noise(5,5,4,s)-.5)*amt*N).astype(int);v=((noise(5,5,4,s+1)-.5)*amt*N).astype(int);return a[(Y+v)%N,(X+u)%N]
rank=lambda a:np.argsort(np.argsort(a,axis=None,kind='stable')).reshape(a.shape)/a.size
ridge=lambda a:1-np.abs(a*2-1)*2
# ripples: dark water with few, thin, bright streaks, long over U. h: how many more of them
def ripples(h=1,s=61):
    big=ridge(warp(noise(9*h,36*h,2,s),.05,s+1));mid=warp(noise(26*h,92*h,2,s+4),.04,s+5);fine=warp(noise(56*h,190*h,1,s+2),.02,s+8)
    return rank(.18*big+.75*mid+.65*fine+.5*noise(3*h,7*h,3,s+3))**3.2
tear=rank(noise(60,90,3,37)+.6*noise(140,200,1,38))
# lace: torn lines between rounded holes, in patches with ragged edges
def lace(cx,cy,s,w,thick):
    e=cells(cx,cy,s,w)+.30*(tear-.5);return ss(-.03,.05,thick*(.25+.75*ss(.2,.8,noise(11,13,3,s+6)))-e)
# broken streaks
def torn(cx,cy,cover,s,w=.10):
    l=ridge(warp(noise(cx,cy,5,s+1),w,s+5));f=warp(noise(cx*4,cy*4,4,s+2),w*.5,s+7);h=np.clip(cells(cx*3,cy*3,s+3,.05),0,1)
    r=rank(rank(noise(3,3,3,s))*.55+rank(l)*.75+rank(f)*.55-.35*ss(.25,.8,h));return ss(1-cover-.018,1-cover+.03,r)*np.clip(.55+.45*(r-(1-cover))/max(cover,.02)+.35*(rank(f)-.5),.35,1)
from scipy.ndimage import gaussian_filter
def save(n,bright,foam,dark,foamA):
    d=dark*(1-bright);f=gaussian_filter(foam,.8,mode='wrap')*foamA;a=np.maximum(d,f);c=f/np.maximum(f,d+.02)*(.84+.16*noise(50,50,2,40))*(f>.02)
    Image.fromarray((np.clip(np.stack([c,a],-1),0,1)*255).astype('uint8'),'LA').save(f'{out}/look{n}.png');print(n,'foam',(f>.3).mean().round(3),'dark',d.mean().round(2))
where=rank(warp(noise(2,3,5,31),.12,32));patch=ss(.34,.62,where+.18*(tear-.5))
f=np.maximum(lace(15,30,41,.09,.19)*np.minimum(1,patch*1.6),.75*lace(34,62,51,.05,.23)*ss(.28,.72,where+.15*(rank(noise(13,19,3,35))-.5)))
f*=(.55+.45*ss(.10,.55,rank(noise(48,80,3,39))))*(.80+.20*ss(.05,.35,cells(110,150,47,.02))) # bubbles leave small holes
W=ripples();save('0',W,f,.9,.92)
Image.fromarray((.9*(1-W)*255).clip(0,255).astype('uint8')).resize((N//2,N//2),Image.BOX).save(f'{out}/lookR.png') # the ripples of 0 alone, for water without lace
S=ripples(1);save('1',S,torn(7,8,.19,25),.55,.85);save('2',S,torn(7,8,.30,35),.75,.8);save('3',S,torn(7,8,.68,45),.5,.9)
# the tube's wall: navy, drawn into long thin streaks up the wall
L=rank(.45*ridge(warp(noise(12,60,3,71),.14,72))+.45*ridge(warp(noise(30,130,2,73),.10,75))+.9*noise(6,9,4,74)+.3*tear)**2.6
# big torn sheets of foam with navy between them: threads and holes in wide patches with ragged edges
pt=rank(warp(noise(5,3,5,81),.16,82));pt=ss(.50,.80,pt+.22*(tear-.5))
th=ridge(warp(noise(22,20,4,83),.12,84));fi=rank(warp(noise(60,70,3,85),.06,86))
k=pt*(.30+.70*ss(.45,.95,rank(th)+.35*(fi-.5)))*(.55+.45*fi)+.5*ss(.93,.99,rank(th)+.1*(fi-.5))*(1-pt)
save('T',L**1.3*.45,k.clip(0,1),.85,.48)
