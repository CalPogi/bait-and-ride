from common import *
CY=-50; SZ=2.9          # camera distance, water line height at y=0
def at_depth(z,y): return z*(y-CY)/-CY
def rgba(w,h): return Image.new('RGBA',(w,h),(0,0,0,0))
def water_back(y=55):
    W,H=1024,1024
    top=at_depth(SZ,y); bot=at_depth(-16,y)
    stops=[0,.12,.35,.65,1]; cols=[(46,196,232),(20,142,212),(10,80,160),(5,36,96),(2,12,44)]
    t=np.linspace(0,1,H)
    a=np.stack([np.interp(t,stops,[c[i] for c in cols]) for i in range(3)],-1)
    im=Image.fromarray(np.broadcast_to(a[:,None],(H,W,3)).astype(np.uint8)).convert('RGBA')
    card(im,(0,y,(top+bot)/2),140,top-bot,'water',1.0)
def shafts(y,strength,seed):
    W,H=1600,900; r=random.Random(seed); L=Image.new('L',(W,H),0); g=ImageDraw.Draw(L)
    for i in range(9):
        x=r.uniform(0,W); w=r.uniform(25,80)
        g.polygon([(x,0),(x+w,0),(x+w*2.2+260,H),(x+260-w,H)],fill=int(r.uniform(90,200)))
    L=L.filter(ImageFilter.GaussianBlur(16))
    fade=Image.fromarray((np.clip(1-np.linspace(0,1,H)*1.15,0,1)*255*strength).astype(np.uint8)[:,None].repeat(W,1))
    im=Image.new('RGBA',(W,H),(190,245,255,0)); im.putalpha(ImageChops.multiply(L,fade))
    top=at_depth(SZ,y); h=at_depth(24,y)
    card(im,(0,y,top-h/2),at_depth(56,y),h,f'shaft{seed}',1.0)
def surface(y=1.0):
    W,H=2048,128; x=np.arange(W)
    wav=40+7*np.sin(x*.021)+4*np.sin(x*.057+1)+2*np.sin(x*.13)
    Y=np.arange(H)[:,None]; d=Y-wav[None,:]
    rgb=np.zeros((H,W,3)); a=np.zeros((H,W))
    band=(d>=0)&(d<70); a[band]=(1-d[band]/70)**1.5*190; rgb[band]=(120,232,255)
    rim=np.abs(d)<7; a[rim]=255; rgb[rim]=(240,255,255)
    im=Image.fromarray(np.dstack([rgb,a]).astype(np.uint8),'RGBA')
    w=at_depth(56,y); h=w*H/W; z=at_depth(SZ,y)
    card(im,(0,y,z-h/2+h*40/H),w,h,'surf',1.0)
def bubble(at,s,i):
    n=128; im=rgba(n,n); g=ImageDraw.Draw(im)
    g.ellipse((8,8,120,120),fill=(150,230,255,45),outline=(210,250,255,210),width=8)
    g.ellipse((32,28,56,50),fill=(255,255,255,230))
    card(im,at,s,s,f'bub{i%3}',1.0)
def shade(f,tint,glowk,ink):
    for o in f.children_recursive:
        if o.type!='MESH': continue
        for m in o.data.materials:
            t=m.node_tree
            b=next((x for x in t.nodes if x.type=='BSDF_PRINCIPLED'),None)
            if not b: continue
            i=next(x for x in t.nodes if x.type=='TEX_IMAGE')
            mx=t.nodes.new('ShaderNodeMixRGB'); mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; mx.inputs[2].default_value=(*tint,1)
            t.links.new(i.outputs[0],mx.inputs[1]); t.links.new(mx.outputs[0],b.inputs['Base Color']); t.links.new(mx.outputs[0],b.inputs['Emission Color'])
            b.inputs['Emission Strength'].default_value=glowk; b.inputs['Specular IOR Level'].default_value=.1; b.inputs['Roughness'].default_value=.9
    for o in f.children_recursive:
        if o.type=='MESH':
            for k,m in enumerate(o.data.materials):
                if m.name.startswith('ink'): o.data.materials[k]=ink_mat(ink)
def scene():
    start(sun=(.6,-.35,.2), sky=("#1173e6","#4db8ff","#d8f5ff"), seed=2)
    water_back()
    glow((-27,30,at_depth(12.5,30)),20,'#fff2a8',1.0,power=2.2)
    glow((-27,29,at_depth(12.5,29)),5.5,'#fffbe0',1.0,power=.35)
    F=(7.5,12,-9.6)
    w=fish('blue-whale',F,47,turn=2.02,pitch=.06,roll=0,curl=-.45,up=.15,light=.2)
    print([o.name for o in w.children_recursive], [s.name for o in w.children_recursive if o.type=='MESH' for s in o.data.materials])
    shade(w,(.032,.085,.24),.42,(.04,.55,.95))
    eyes=[w.matrix_world@w.pose.bones[n].head for n in ('EyeL','EyeR')]
    m=mouth(w,.55,-.1); print('eyes',eyes,'mouth',m)
    cam=V((0,CY,0))
    for k,e in enumerate(eyes):
        glow(e+(cam-e).normalized()*2.6,8.5,'#38f0ff',.9,power=2.0); glow(e+(cam-e).normalized()*2.9,2.3,'#d8ffff',1.0,power=.8)
    for o in w.children_recursive:
        if o.type=='MESH' and not o.name.endswith('_ink'):
            C.view_layer.update()
            me=shell(D.meshes.new_from_object(o.evaluated_get(C.evaluated_depsgraph_get())), o.dimensions.length/max(o.scale)/700)
            me.materials.clear(); me.materials.append(ink_mat((.03,.30,.62)))
            q=link(D.objects.new("rim",me)); q.matrix_world=Matrix.Translation(cam)@Matrix.Scale(1.3,4)@Matrix.Translation(-cam)@o.matrix_world; q.visible_shadow=q.visible_diffuse=False
    for e in eyes:
        glow(e+(cam-e).normalized()*3.2,3.2,"#8ffcff",.36,power=.8); glow(e+(cam-e).normalized()*3.6+V((-.45,0,.45)),.9,"#ffffff",1.0,power=.35)
    deep=np.zeros((256,8,4),np.uint8); deep[...,:3]=(2,10,40); deep[...,3]=(np.clip(np.linspace(-.6,1,256),0,1)*235).astype(np.uint8)[:,None]
    card(Image.fromarray(deep,'RGBA'),(0,-2,-10),60,11,'deep')
    shafts(1.8,.28,3)
    surface(1.0)
    # the little angler
    S=1.2; B=(-15,0,SZ+.1); tilt=(.04,.03)
    board(B,turn=-1.75,tilt=tilt,scale=S)
    g,R,L=rider_two_hands((.9,-.1,.55),.9,at=(B[0],B[1],B[2]+.26),turn=-2.45,pose='tow',face='awe',tilt=(0,0),scale=S,look=-.4,twist=.05,nod=.28,lean=-.18,
                L=(-1.1,1.15,2.3),R=(-.25,1.4,2.2),FL=(-.97,.5,0),FR=(.98,-.45,0))
    face_light('awe',.3)
    tip=rod(R,(.9,-.1,.55),(m.x,m.y,m.z),length=6.0,bend=.8); line(tip,m,r=.06)
    k=(tip.z-SZ+.2)/(tip.z-m.z); end=tip.lerp(m,k); tube([tip+V((0,.2,0)),end+V((0,.2,0))],.14,.14,mat('dline','#14305e'))
    splash((-13,0,SZ),1.7,count=40,up=.5,seed=3,crown=False)
    for i,(n,p,l,t) in enumerate([('clownfish',(-19,3,-3.5),1.9,-1.5),('blue-tang',(16.5,0,-1.2),2.0,1.9),('yellow-tang',(19.5,1,-3.2),1.5,1.8)]):
        fish(n,p,l,turn=t,light=.3)
    r=random.Random(11)
    for i in range(24):
        cx,cz=r.choice([(-9,-8),(-20,-10),(19,-9),(m.x-1,m.z+2)])
        bubble((cx+r.gauss(0,1.2),-1,cz+r.gauss(0,2)),r.uniform(.25,1.0),i)
    render(2,(0,CY,0),(0,0,0),35)
def words():
    im=pop(bare(2),1.08,1.03)
    im=text(im,"WHAT'S ON YOUR LINE?",(1185,118),104,"#fff3c4","#10336e",wide=15)
    done(2,im)
if MODE=='text': words()
else: scene()
