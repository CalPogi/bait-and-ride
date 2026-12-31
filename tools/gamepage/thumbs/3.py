from common import *
def pane(y,x0,x1,z0,z1,top,bot,atop,abot,name,rim=False):
    H=512; t=np.linspace(0,1,H)
    a=np.zeros((H,64,4))
    for i in range(3): a[...,i]=(top[i]+(bot[i]-top[i])*t)[:,None]
    a[...,3]=(atop+(abot-atop)*t)[:,None]*255
    if rim: a[:9]=(235,255,255,235)
    card(Image.fromarray(a.clip(0,255).astype(np.uint8),'RGBA'),((x0+x1)/2,y,(z0+z1)/2),x1-x0,z1-z0,name)
def scene():
    start(sun=(.78,-.3,.1), sky=("#1780ee","#4cbcff","#d4f4ff"), seed=4)
    map_data(); sea()
    piece('Isle',(0,0,0))
    SX,SY,SZ_=1.4,1.1,.78; TZ=1.3
    piece('TankReef',(0,0,TZ),scale=(SX,SY,SZ_))
    W,Y,TOP,FL=17.3,7.2,TZ+27.9*SZ_,3.2
    box(2*W,2*Y,.5,.1,mat('floor','#f7d98a',rough=.9,glow=.12)).location=(0,0,FL-.1)
    pane(Y-.2,-W,W,FL,TOP,(70,200,240),(8,92,176),.80,.95,'back',True)
    pane(-Y,-W,W,FL,TOP,(170,235,255),(120,215,250),.07,.04,'front')
    pane(-Y-.05,-W,W,TOP-.35,TOP+.05,(235,255,255),(235,255,255),.95,.95,'lid')
    r=random.Random(3)
    # weeds, pebbles and corals on the floor
    for i in range(46):
        x=r.uniform(-W+1,W-1); y=r.uniform(1.5,5.8); col=r.choice(['#22b573','#3fd18a','#ff6f91','#ff9f45','#b86bff'])
        h=r.uniform(1.5,4.2); ph=r.random()*6
        tube([(x+math.sin(ph+k*.8)*.3,y,FL+h*k/6) for k in range(7)],.32,.14,mat('weed'+col[1:],col,glow=.3),ink=.04)
    blobs([((r.uniform(-W+1,W-1),r.uniform(-6,6),FL+.2),r.uniform(.25,.6)) for i in range(30)],'#ffc9a0',.15)
    # fish: name, x, y, z, length, turn
    R,L=-1.95,1.95
    F=[('angelfish',-13.6,0,17.0,6.2,R),('phoenix-fish',-5.6,1,16.8,9.0,-1.8),('parrotfish',3.0,-1,17.2,7.0,L),('blue-tang',9.6,1,16.6,5.8,L),('lionfish',14.6,0,17.0,5.6,L),
       ('pufferfish',-13.8,-2,12.4,5.2,-2.3),('sakura-bream',-4.0,-2,11.4,9.0,L),('clownfish',3.4,-3,11.8,5.8,-2.2),('great-white',11.2,1,11.8,9.0,L),
       ('yellow-tang',-9.0,2,11.0,4.6,R),('mandarinfish',-2.8,-1,6.4,6.0,R),('golden-turtle',3.0,-2,6.6,7.2,-2.0),('seahorse',8.0,-3,7.0,5.2,L+.35),
       ('butterflyfish',11.4,-3,6.4,4.8,L),('octopus',14.6,1,7.2,5.8,2.7),('moorish-idol',-9.6,1,14.6,4.6,R),('mahi-mahi',-8.8,3,6.4,6.6,R),('damselfish',-.6,3,15.2,4.4,R)]
    for i,(n,x,y,z,l,t) in enumerate(F):
        fish(n,(x,y,z+(.7 if z>9 else .2)),l*1.07,turn=t,pitch=r.uniform(-.08,.1),curl=r.uniform(-.25,.25),light=.3)
    bub=[]
    for i in range(46):
        bx=r.choice([-15.5,-8,-.5,6,15.8])+r.gauss(0,.5); bub.append(((bx,r.uniform(2,5),r.uniform(5,21)),r.uniform(.1,.33)))
    blobs(bub,'#dff8ff',.5)
    # the happy owner
    rider((-12.6,-20,3.0),turn=math.pi-.18,pose='hold',face='joy',scale=1.45,nod=-.28,L=(-2.7,.4,4.7),R=(2.7,.4,4.7),look=.05)
    face_light('joy',.25)
    piece('Palm1',(-24.5,-4,2.6),turn=2.6,scale=1.25); piece('Palm1',(25,-3,2.6),turn=.5,scale=1.15)
    piece('SeaRock',(20,-15,2.0),scale=.55); piece('SeaRock',(-21,-13,2.0),turn=2,scale=.45); piece('SeaRock',(12.5,-19,1.8),turn=1,scale=.22)
    render(3,(0,-68,12.6),(0,0,12),46)
def words():
    im=pop(bare(3),1.1,1.04)
    im=text(im,"FILL YOUR AQUARIUM!",(960,100),112,"#fff3c4","#5a2a0c",wide=15)
    done(3,im)
if MODE=='text': words()
else: scene()
