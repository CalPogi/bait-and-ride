"""The light pattern on the sea as one tile that repeats, from the same rules as Controllers/Water.luau: python sheet_web.py OUT.png [PREVIEW.jpg]"""
import math, sys
from PIL import Image, ImageDraw
import numpy as np
C=10;F=math.floor
def h(x,y,k):
    s=math.sin(x*127.1+y*311.7+k*74.7)*43758.5453;return s-F(s)
def st(a,b,x):
    u=min(1,max(0,(x-a)/(b-a)));return u*u*(3-2*u)
def noise(x,y,n,k):
    i,j=F(x),F(y);u,v=st(0,1,x-i),st(0,1,y-j)
    n=int(n)
    a,b,c,d=h(i%n,j%n,k),h((i+1)%n,j%n,k),h(i%n,(j+1)%n,k),h((i+1)%n,(j+1)%n,k)
    return (a+(b-a)*u)*(1-v)+(c+(d-c)*u)*v
def seed(i,j):
    a,b=i%C,j%C;return(i+.12+.76*h(a,b,0),j+.12+.76*h(a,b,5))
def bent(p):
    u,v=p[0]*5/C,p[1]*5/C
    return((p[0]+noise(u,v,5,11)*1.4)/.27,(p[1]+noise(u,v,5,12)*1.4)/.27)
def web():
    out=[]
    for j in range(C):
        for i in range(C):
            me=seed(i,j);cell=[((me[0]+x,me[1]+y),False) for x,y in((-3,-3),(3,-3),(3,3),(-3,3))]
            for dj in range(-2,3):
                for di in range(-2,3):
                    if di==0==dj: continue
                    o=seed(i+di,j+dj);w=(o[0]-me[0],o[1]-me[1]);m=((o[0]+me[0])/2,(o[1]+me[1])/2);cut=[]
                    D=lambda p:(p[0]-m[0])*w[0]+(p[1]-m[1])*w[1]
                    for n,a in enumerate(cell):
                        b=cell[(n+1)%len(cell)];da,db=D(a[0]),D(b[0])
                        if da<=0: cut.append(a)
                        if (da<=0)!=(db<=0):
                            t=da/(da-db);at=(a[0][0]+(b[0][0]-a[0][0])*t,a[0][1]+(b[0][1]-a[0][1])*t)
                            cut.append((at,(dj>0 or(dj==0 and di>0)) if da<=0 else a[1]))
                    cell=cut
            L=len(cell);lit=st(.25,.75,noise(i*.5,j*.5,C/2,3))
            for n,a in enumerate(cell):
                if a[1]:
                    b=cell[(n+1)%L]
                    out.append(([bent((a[0][0]+(b[0][0]-a[0][0])*q/12,a[0][1]+(b[0][1]-a[0][1])*q/12)) for q in range(13)],lit))
    return out
TILE=C/.27;N=1024;S=4
def layer(wide,op):
    """alpha of round strokes; overlaps take the stronger one"""
    M=N*S;k=M/TILE;im=Image.new('L',(M,M),0);d=ImageDraw.Draw(im)
    for pts,lit in sorted(web(),key=lambda q:q[1]):
        a=round(255*(.25+.75*lit)*op)
        for ox in(-1,0,1):
            for oy in(-1,0,1):
                q=[((x/TILE+ox)*M,(y/TILE+oy)*M) for x,y in pts]
                if max(p[0] for p in q)<-60 or min(p[0] for p in q)>M+60 or max(p[1] for p in q)<-60 or min(p[1] for p in q)>M+60: continue
                r=wide*k/2;d.line(q,fill=a,width=round(2*r))
                for x,y in q: d.ellipse((x-r,y-r,x+r,y+r),fill=a)
    return np.asarray(im.resize((N,N),Image.LANCZOS)).astype(np.float32)/255
if __name__=='__main__':
    line=layer(.2,.55);soft=layer(.8,.22)
    cl,cs=np.array([170,250,255.]),np.array([40,215,240.])
    a=line+soft*(1-line)
    rgb=(cl*line[...,None]+cs*(soft*(1-line))[...,None])/np.maximum(a,1e-4)[...,None]
    rgb[a<.004]=cs
    out=np.dstack([rgb,a*255]).round().clip(0,255).astype(np.uint8)
    im=Image.fromarray(out,'RGBA');im.save(sys.argv[1])
    sea=Image.new('RGBA',(N,N),(12,142,186,255));sea.alpha_composite(im)
    p=Image.new('RGB',(N*2,N*2))
    for x in(0,N):
        for y in(0,N): p.paste(sea.convert('RGB'),(x,y))
    if len(sys.argv)>2: p.resize((1100,1100)).save(sys.argv[2],quality=92)
    print(len(web()),'edges',a.max())
