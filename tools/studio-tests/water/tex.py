import numpy as np
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter
from PIL import Image
rng=np.random.default_rng(7);N=1024
def noise(cx,cy,oct=4,seed=0):
    r=np.random.default_rng(seed);o=np.zeros((N,N));m=0;a=1
    yy,xx=np.mgrid[0:N,0:N]
    for i in range(oct):
        gx,gy=cx<<i,cy<<i
        if gx>N//3 or gy>N//3:break
        g=r.random((gy,gx));u=xx/N*gx;v=yy/N*gy;i0=u.astype(int);j0=v.astype(int);f=u-i0;h=v-j0;f=f*f*(3-2*f);h=h*h*(3-2*h)
        G=lambda j,i:g[j%gy,i%gx]
        o+=a*((G(j0,i0)*(1-f)+G(j0,i0+1)*f)*(1-h)+(G(j0+1,i0)*(1-f)+G(j0+1,i0+1)*f)*h);m+=a;a*=.5
    return o/m
def cells(cx,cy,seed,warp=.03):
    # distance to the edge between rounded holes, tiling
    r=np.random.default_rng(seed);P=np.array([((i+.1+.8*r.random())/cx,(j+.1+.8*r.random())/cy) for j in range(cy) for i in range(cx)])
    s=np.array([cx,cy]);A=np.concatenate([P+[a,b] for a in(-1,0,1) for b in(-1,0,1)])*s;T=cKDTree(A)
    yy,xx=np.mgrid[0:N,0:N]/N;u=xx+(noise(6,6,4,seed+1)-.5)*warp*2;v=yy+(noise(6,6,4,seed+2)-.5)*warp*2
    d,_=T.query(np.stack([u*cx,v*cy],-1),k=2,workers=-1);return d[...,1]-d[...,0]
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def foam(cx,cy,amount,seed,patchy,warp=.03):
    e=cells(cx,cy,seed,warp)*1.1+(cells(cx*3,cy*3,seed+9,warp)-.35)*.10;g=noise(5,5,4,seed+20);p=noise(3,3,3,seed+30)
    a=amount*(1-patchy+patchy*2*ss(.34,.66,p));th=a*(.42+.72*ss(.2,.8,g));k=ss(-.05,.05,th-e)*ss(.02,.12,a)
    small=cells(cx*2,cy*2,seed+40,warp);a2=a*.55*ss(.3,.6,a);return np.maximum(k,.75*ss(-.05,.05,a2*(.42+.72*g)-small))
LV=[('0',foam(12,9,.13,5,1.0)*.5),('1',foam(12,9,.24,5,.85)),('2',foam(12,9,.43,5,.6)),('3',foam(12,9,.85,5,.35)),('T',foam(16,3,.40,5,.6,.02))]
white=noise(24,24,4,99)
for n,a in LV: Image.fromarray((a*255).astype('uint8')).save(f'foam{n}.png')
Image.fromarray((np.clip(.25+.95*white,0,1)*255).astype('uint8')).save('white.png')
# ripples: long crests along the wave plus finer ones, as a height field, then normals
rid=lambda n:1-np.abs(n*2-1)*1.7
h=rid(noise(3,7,4,11))*1.0+rid(noise(7,13,4,18))*.42+rid(noise(19,24,3,25))*.16
h=np.pad(h,16,mode='wrap');h=gaussian_filter(h,1.0)[16:-16,16:-16]
dx=(np.roll(h,-1,1)-np.roll(h,1,1))*N/2;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*N/2
k=.016;n=np.stack([-dx*k,-dy*k,np.ones_like(h)],-1);n/=np.linalg.norm(n,axis=-1,keepdims=True)
print('slope',np.hypot(dx*k,dy*k).mean(),np.hypot(dx*k,dy*k).max())
Image.fromarray(((n*.5+.5)*255).astype('uint8')).resize((512,512),Image.LANCZOS).save('normal.png')
Image.fromarray((np.clip((h-h.min())/(h.max()-h.min()),0,1)*255).astype('uint8')).save('height.png')
# wake: a torn ribbon, U across, V along (tiles)
yy,xx=np.mgrid[0:512,0:256];s=np.abs(xx/255*2-1)
def rs(a): return np.asarray(Image.fromarray((a*255).astype('uint8')).resize((256,512)))/255.
e=rs(np.clip(cells(5,10,71)*1.1,0,1));g=rs(noise(6,12,4,72));e2=rs(np.clip(cells(14,28,73)*1.1,0,1))
edge=1.0-s-.75*(g-.3);a=ss(0,.14,edge)*np.maximum(ss(-.04,.06,.42+.35*(1-s)-e*.9),0)
Image.fromarray((a*255).astype('uint8')).save('wake.png')
w=np.clip(.62+.5*g+.15*(1-e2),0,1);Image.fromarray((w*255).astype('uint8')).save('wakew.png')
yy,xx=np.mgrid[0:128,0:128]/127*2-1;r=np.hypot(xx,yy);n=np.asarray(Image.fromarray((noise(4,4,4,80)*255).astype('uint8')).resize((128,128)))/255.
Image.fromarray((np.clip(ss(1,.15,r+.9*(n-.5)),0,1)*ss(1,.8,r)*255).astype('uint8')).save('puff.png')
