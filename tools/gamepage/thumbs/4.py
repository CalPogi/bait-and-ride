from common import *
XT,XB=930,740          # the dividing line at the top and bottom, in 1920x1080 pixels
import kit
_old=kit._face
def _meh(mood):
    if mood!='meh': return _old(mood)
    k=4; im=Image.new('RGB',(256*k,256*k),kit.SKIN); g=ImageDraw.Draw(im)
    E=lambda x,y,rx,ry,c: g.ellipse([(x-rx)*k,(y-ry)*k,(x+rx)*k,(y+ry)*k],c)
    L=lambda pts,c,w: (g.line([(a*k,b*k) for a,b in pts],c,w*k,'curve'),[E(a,b,w/2,w/2,c) for a,b in pts])
    for x in (84,172): E(x,126,17,23,'#2b1a14'); E(x+6,117,7,7,'#fff'); E(x-5,136,3.5,3.5,'#fff')
    for q in (-1,1): L([(128+q*70,96),(128+q*24,80)],'#5b3320',10)   # worried brows
    for x in (54,202): E(x,162,15,9,'#ff9d86')
    L([(102,188),(115,180),(128,177),(141,180),(154,188)],'#7d2320',9)     # a little frown
    return im
kit._face=_meh
def backdrop():
    W,H=1920,1080
    def side(top,bot,ray,cx,cy,ra):
        t=np.linspace(0,1,H)[:,None,None]
        a=np.array(top,float)*(1-t)+np.array(bot,float)*t
        a=np.broadcast_to(a,(H,W,3)).copy()
        y,x=np.mgrid[0:H,0:W]; ang=np.arctan2(y-cy,x-cx); d=np.hypot(x-cx,y-cy)
        k=(np.sin(ang*16)>0)*np.clip(1-d/1300,0,1)*ra
        k=k+np.clip(1-d/600,0,1)**1.6*.75
        a+= (np.array(ray,float)-a)*np.clip(k,0,1)[...,None]
        return Image.fromarray(a.clip(0,255).astype(np.uint8))
    L=side((92,196,255),(190,238,255),(235,252,255),420,620,.35)
    R=side((40,10,92),(112,36,170),(255,150,60),1370,450,.42)
    m=Image.new('L',(W,H),0); ImageDraw.Draw(m).polygon([(XT,0),(W,0),(W,H),(XB,H)],fill=255)
    im=Image.composite(R,L,m); g=ImageDraw.Draw(im)
    g.line([(XT+4,-20),(XB-4,H+20)],(58,29,14),40); g.line([(XT+4,-20),(XB-4,H+20)],(255,255,255),22)
    # a patch of water under each board, so neither one floats
    for cx,cy,rx in ((405,985,330),(1500,1005,290)):
        for f,c in ((1.0,(31,150,224)),(.8,(70,196,240)),(.52,(190,240,255))):
            g.ellipse((cx-rx*f,cy-50*f,cx+rx*f,cy+50*f),c)
    return im.convert('RGBA')
def scene():
    start(sun=(.8,-.35,.1), energy=3.0, clouds=False)
    CY=-40; y=16; k=(y-CY)/-CY
    card(backdrop(),(0,y,0),28.8*k,16.2*k,'bg')
    # left: the tiny catch
    S=1.5; B=(-8.3,0,-6.4)
    board(B,turn=-1.35,scale=1.2,tilt=(0,0))
    g,R,L=rider((B[0],B[1],B[2]+.3),turn=math.pi+.12,pose='show',face='meh',scale=S,nod=-.02,look=-.08,
                L=(-.62,1.55,2.75),R=(.62,1.55,2.75),FL=(-.55,.1,0),FR=(.55,-.1,0))
    c=(R+L)/2
    fish('clownfish',(c.x+.05,c.y-.45,c.z+.3),2.1,turn=-1.95,light=.35)
    # right: the giant
    glow((5.5,9,1.5),22,'#ffd23c',1.0,power=1.5)
    F=(5.0,3.0,.7)
    fish("phoenix-fish",F,15.6,turn=2.12,pitch=.08,curl=.3,light=.34)
    B2=(8.2,-3.5,-6.75)
    board(B2,turn=-1.75,scale=1.05)
    rider((B2[0],B2[1],B2[2]+.27),turn=math.pi-.15,pose="hold",face="joy",scale=1.08,nod=-.15,look=.1,L=(-2.2,.4,4.9),R=(2.2,.4,4.9))
    for f in ('meh','joy'): face_light(f,.25)
    blobs([((x,z,h),s) for x,z,h,s in [(12.3,0,3.5,.16),(-.2,0,-3.4,.12),(10.5,0,-3.0,.2),(1.3,0,5.4,.14),(13.0,0,-1.2,.11),(2.0,0,-5.4,.18)]],'#ffe27a',1.6)
    render(4,(0,CY,0),(0,0,0),50)
def words():
    im=pop(bare(4),1.08,1.03)
    im=text(im,"1 KG",(385,150),190,"#ffffff","#10336e",wide=20,tilt=4)
    im=text(im,"10,000 KG",(1420,140),180,"#ffd23c","#4a1c04",wide=20,tilt=-3)
    done(4,im)
if MODE=='text': words()
else: scene()
