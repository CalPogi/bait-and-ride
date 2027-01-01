# Key art of the Events page, put together from pictures the game already has: a background and a hero per event,
# as separate layers. Output: assets/art/ui/events. Run from the repo root.
import random, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance, ImageChops
from scipy import ndimage as nd
A='assets/art/'; OUT=A+'ui/events/'; W,H=1600,900
def load(p): return Image.open(A+p).convert('RGBA')
def bare(p,mend=False):  # a fish icon without its white sticker edge: light pixels reached from outside go, then loose bits
    im=load(p); a=np.array(im); body=a[...,3]>60
    if mend:  # the Kraken's picture has see-through spots inside: closed with the colours around them
        lab,n=nd.label(~body); area=nd.sum(~body,lab,range(1,n+1)); edge=set(np.unique(np.concatenate([lab[0],lab[-1],lab[:,0],lab[:,-1]])))
        yy,xx=np.mgrid[0:a.shape[0],0:a.shape[1]]; gap=(xx>a.shape[1]*.74)&(yy>a.shape[0]*.2)&(yy<a.shape[0]*.42)  # a real gap: head to arm
        fill=np.isin(lab,[k for k in range(1,n+1) if k not in edge and not (area[k-1]>40 and gap[lab==k].all())])
        idx=nd.distance_transform_edt(a[...,3]<60,return_distances=False,return_indices=True); near=a[idx[0],idx[1],:3]
        near=np.stack([nd.gaussian_filter(near[...,c].astype(float),2) for c in range(3)],-1); a[fill,:3]=near[fill]; body|=fill
    rgb=a[...,:3].astype(int); inner=nd.binary_erosion(body,iterations=7); deep=nd.distance_transform_edt(body)
    light=((rgb.min(2)>185)&(deep<30))|~inner
    lab,_=nd.label(light); out=np.isin(lab,np.unique(lab[~body]))&light
    if mend: out|=(rgb.min(2)>222)&(np.arange(a.shape[0])[:,None]>a.shape[0]*.6)  # white between the arms
    keep=~out; lab,n=nd.label(keep); big=lab==1+np.argmax(nd.sum(keep,lab,range(1,n+1)))
    soft=nd.gaussian_filter(big.astype(float),.8); a[...,3]=(np.clip((soft-.35)/.5,0,1)*255).astype('uint8')
    im=Image.fromarray(a); return im.crop(im.getbbox())
def cover(im,y=.5,x=.5):
    k=max(W/im.width,H/im.height); im=im.resize((round(im.width*k),round(im.height*k)),Image.LANCZOS)
    l=round((im.width-W)*x); t=round((im.height-H)*y); return im.crop((l,t,l+W,t+H))
def size(im,h): return im.resize((round(im.width*h/im.height),h),Image.LANCZOS)
def glow(c,x,y,r,a):
    yy,xx=np.mgrid[0:H,0:W]; d=np.clip(1-np.hypot(xx-x,yy-y)/r,0,1)**1.8*a
    o=np.zeros((H,W,4),'uint8'); o[...,:3]=c; o[...,3]=(d*255).astype('uint8'); return Image.fromarray(o)
def grade(im,top,low,a):  # a colour wash from top to bottom
    t=np.linspace(0,1,H)[:,None,None]; c=(np.array(top)*(1-t)+np.array(low)*t)*np.ones((H,W,1)); b=np.array(im.convert('RGB')).astype(float)
    m=b/255; s=np.where(m<.5,2*m*c/255,1-2*(1-m)*(1-c/255))*255  # overlay
    return Image.fromarray((b*(1-a)+s*a).clip(0,255).astype('uint8')).convert('RGBA')
def shade(im,c,a):  # darker at the right, where the words are
    x=np.clip((np.linspace(0,1,W)-.42)/.3,0,1)[None,:]*a; o=np.zeros((H,W,4),'uint8'); o[...,:3]=c; o[...,3]=(x*np.ones((H,1))*255).astype('uint8')
    im.alpha_composite(Image.fromarray(o)); return im
def bits(im,c,n,seed,lo=2,hi=7):  # floating lights
    r=random.Random(seed); l=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(l)
    for _ in range(n):
        x,y,s=r.randrange(W),r.randrange(H),r.uniform(lo,hi); d.ellipse([x-s,y-s,x+s,y+s],fill=(*c,r.randrange(90,230)))
    im.alpha_composite(l.filter(ImageFilter.GaussianBlur(5))); im.alpha_composite(l); return im
def bolt(d,x,y,seed,n=9,w=13):
    r=random.Random(seed); p=[(x,y)]
    for _ in range(n): x+=r.randint(-46,46); y+=r.randint(34,62); p.append((x,y))
    d.line(p,fill=(240,225,255,255),width=w,joint='curve'); m=p[n//2]
    if w>4: bolt(d,m[0],m[1],seed+7,5,4)
def sea(hero,line,im=None):  # the hero stands in the water: fades out below `line` (share of its height)
    a=np.array(hero); h=a.shape[0]; y=np.arange(h)/h; a[...,3]=(a[...,3]*np.clip((1-y)/(1-line),0,1)[:,None]**.8).astype('uint8'); return Image.fromarray(a)
def rings(im,cx,cy,c,n=4):
    l=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(l)
    for i in range(n): rx=250+i*62; ry=34+i*13; d.ellipse([cx-rx,cy-ry,cx+rx,cy+ry],outline=(*c,210-i*45),width=9-i*2)
    im.alpha_composite(l.filter(ImageFilter.GaussianBlur(2))); return im
def save(n,im): im.convert('RGB').save(OUT+n+'-bg.png')
def hero(n,im): im.save(OUT+n+'.png')
# Kraken Hunt: night, storm, purple light
b=grade(cover(load('ui/draws/bg-sky.png'),.93),(140,60,230),(70,20,150),.75); b.alpha_composite(glow((190,90,255),620,420,620,.85))
l=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(l); bolt(d,420,-10,3); bolt(d,900,-10,11); b.alpha_composite(l.filter(ImageFilter.GaussianBlur(22))); b.alpha_composite(l.filter(ImageFilter.GaussianBlur(9))); b.alpha_composite(l.filter(ImageFilter.GaussianBlur(1)))
b=rings(b,640,770,(220,190,255)); save('kraken-hunt',bits(shade(b,(28,8,66),.62),(215,160,255),70,1))
hero('kraken-hunt',sea(size(bare('icons/kraken.png',True),720),.84))
# Coin Rush: sunset gold
b=grade(cover(load('ui/draws/bg-boards.png')),(255,190,60),(240,110,20),.55); b.alpha_composite(glow((255,230,120),620,430,640,.9))
save('coin-rush',bits(shade(b,(110,40,6),.6),(255,236,140),80,2))
c=Image.new('RGBA',(900,800)); pile=size(load('ui/generated/icons/coins-pile.png'),520); c.alpha_composite(pile,((900-pile.width)//2,280))
coin=load('ui/generated/icons/coin.png')
for x,y,s,r in [(90,60,150,-18),(330,0,120,12),(600,40,170,20),(760,210,110,-10),(40,280,110,25),(470,170,90,-25)]:
    q=coin.resize((s,s),Image.LANCZOS).rotate(r,expand=True,resample=Image.BICUBIC); c.alpha_composite(q,(x,y))
hero('coin-rush',c.crop(c.getbbox()))
# Giant Tide: the big wave and the whale
b=cover(load('ui/generated/layers/loading-1-background.png')); b.alpha_composite(glow((190,240,255),640,430,560,.55))
save('giant-tide',bits(shade(b,(4,40,120),.66),(235,250,255),60,3))
hero('giant-tide',size(bare('icons/blue-whale.png'),640))
# Pearl Dive: the crystal bay
b=grade(cover(load('ui/draws/bg-spirits.png')),(255,130,200),(170,50,160),.45); b.alpha_composite(glow((255,210,240),620,450,600,.9))
save('pearl-dive',bits(shade(b,(84,12,80),.6),(255,225,245),80,4))
hero('pearl-dive',size(load('ui/generated/icons/pearl.png'),600))
# Rare skies: northern light over the island at night
b=cover(load('ui/draws/bg-rods.png')); yy,xx=np.mgrid[0:H,0:W]; o=np.zeros((H,W,4))
for k,(c,base,ph) in enumerate([((60,255,190),300,0),((90,170,255),230,2),((200,90,255),170,4)]):
    f=base+70*np.sin(xx/210+ph)+30*np.sin(xx/83+ph*2); t=(f-yy); a=np.where(t>0,np.exp(-t/120),np.exp(t/14))*(.6+.4*np.sin(xx/17+ph)*np.sin(xx/41))*.75
    n=o[...,3:]+a[...,None]; o[...,:3]=(o[...,:3]*o[...,3:]+np.array(c)*a[...,None])/np.maximum(n,1e-6); o[...,3:]=n
o[...,3]=o[...,3].clip(0,.9)*255; b.alpha_composite(Image.fromarray(o.clip(0,255).astype('uint8')))
save('rare-skies',bits(shade(b,(8,16,60),.6),(190,255,240),70,5))
