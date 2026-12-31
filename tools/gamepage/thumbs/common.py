import sys, math
import random
import numpy as np
sys.path.insert(0,'/home/user/bait-and-ride/tools/gamepage')
from kit import *
MODE = sys.argv[1] if len(sys.argv)>1 else 'prev'
def render(n, cam, target, lens, roll=0):
    if MODE=='final':
        shoot(f'/tmp/w/thumbs/{n}-bare.png',1920,1080,cam,target,lens,32,roll=roll)
    else:
        shoot(f'/tmp/w/thumbs/{n}-prev.png',480,270,cam,target,lens,8,roll=roll)
def bare(n): return Image.open(f'/tmp/w/thumbs/{n}-bare.png').convert('RGB')
def done(n,im):
    im.save(f'/tmp/w/thumbs/{n}.png'); im.resize((384,216),Image.LANCZOS).save(f'/tmp/w/thumbs/{n}-small.png')

def mouth(f, fwd=.75, up=.0):
    b = f.pose.bones['JawZF'].head
    return f.matrix_world @ (b + V((0, fwd, up)))

def soft_trail(pts, wide, name='trail', colours=("#fff3a0","#ffb02a","#ff5a14"), alpha=.95):
    """Glowing trail with feathered sides and ends (no hard edge)."""
    pts=ribbon(pts, wide, colours, name=name+'_tmp')
    T,Y=np.meshgrid(np.linspace(0,1,256),np.linspace(-1,1,64))
    c=np.array([[int(h.strip('#')[i:i+2],16) for i in (0,2,4)] for h in colours],float)
    e=np.clip(T*.8+np.abs(Y)*.6,0,1)*(len(c)-1)
    rgb=np.stack([np.interp(e,range(len(c)),c[:,i]) for i in range(3)],-1)
    a=np.clip(1-Y*Y,0,1)**2.2*np.clip((1-T)*1.3,0,1)**1.2*np.clip(T*8+.4,0,1)*alpha
    im=Image.fromarray(np.dstack([rgb,a*255]).clip(0,255).astype(np.uint8),'RGBA')
    pts.data.materials.clear(); pts.data.materials.append(card_mat(name,im,1.15))
    return pts

def spray(at, size, seed=1, n=34, up=1.0):
    """Soft splash: a low bank of big overlapping foam, then a few long drops thrown outwards."""
    r=random.Random(seed); at=V(at); base=[]
    for i in range(70):
        a=r.random()*math.tau; d=size*r.random()**.6
        base.append((at+V((math.cos(a)*d, math.sin(a)*d*.6, r.uniform(0,.35)*size*(1-d/size))), size*r.uniform(.14,.27)*(1.15-.6*d/size)))
    blobs(base)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=1)
    o=C.object; v0=np.array([v.co for v in o.data.vertices]); f0=[tuple(p.vertices) for p in o.data.polygons]; D.objects.remove(o)
    vs=[]; fs=[]
    for i in range(n):
        a=math.pi*(i+r.uniform(.2,.8))/n  # fan across the picture
        d=V((math.cos(a), r.uniform(-.3,.3), math.sin(a)*up)).normalized()
        dist=size*r.uniform(.75,1.75); p=np.array(at+d*dist)
        rad=size*r.choice([.02,.03,.045,.06,.085])*r.uniform(.8,1.2); long=r.uniform(2.0,3.8)
        dn=np.array(d); along=v0@dn
        taper=np.where(along<0, 1+along*.85, 1.0)[:,None]
        v=((v0-np.outer(along,dn))*taper + np.outer(along*long,dn))*rad
        v*= 1.0
        v*=1.0
        vv=v + p
        fs+= [tuple(k+len(vs) for k in f) for f in f0]; vs+=vv.tolist()
    me=D.meshes.new('drops'); me.from_pydata(vs,[],fs); me.shade_smooth()
    me.materials.append(mat('drop','#e4f9ff',glow=.25,rough=.3)); link(D.objects.new('drops',me))

def face_light(face, amount=.28):
    m=D.materials['face-'+face]; t=m.node_tree
    b=next(x for x in t.nodes if x.type=='BSDF_PRINCIPLED'); i=next(x for x in t.nodes if x.type=='TEX_IMAGE')
    t.links.new(i.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=amount

if MODE=='mid':
    def render(n, cam, target, lens, roll=0):
        shoot(f'/tmp/w/thumbs/{n}-prev.png',960,540,cam,target,lens,8,roll=roll)

def rider_two_hands(way, up, **kw):
    """A rider whose other hand also grips the rod, `up` studs along it from the right palm."""
    g,R,L=rider(**kw)
    want=g.matrix_world.inverted() @ (R + V(way).normalized()*up)
    for o in list(g.children_recursive)+[g]: D.objects.remove(o)
    kw['L']=tuple(want)
    g,R,L=rider(**kw)
    print('grip gap', (L - (R + V(way).normalized()*up)).length)
    return g,R,L
