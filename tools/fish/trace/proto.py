import sys, time, numpy as np, scipy.sparse as sp, scipy.sparse.linalg as sla
from scipy import ndimage as ndi
from scipy.spatial import Delaunay, cKDTree
from PIL import Image, ImageDraw, ImageFont
from fishdef import FISH
name=sys.argv[1]; mode=sys.argv[2] if len(sys.argv)>2 else 'mix'   # mix | mirror | relief
F=FISH[name]; t0=time.time()
icon=np.asarray(Image.open(f'/home/user/bait-and-ride/assets/art/icons/{name}.png').convert('RGBA')).astype(float)/255
H,W=icon.shape[:2]; rgb=icon[...,:3]; art_rgb=rgb.copy(); al=icon[...,3]
# ---------- 1 remove the white sticker edge
white=(rgb.min(2)>.72)&(rgb.max(2)-rgb.min(2)<.14)|(al<.9)
lab,_=ndi.label(np.pad(white,1,constant_values=True)); art=(lab!=lab[0,0])[1:-1,1:-1]
art=ndi.binary_erosion(ndi.binary_opening(art,iterations=1),iterations=1)
def spline(P,n=12):
    P=np.array(P,float); t=np.linspace(0,1,n,endpoint=False)[:,None]
    a,b,c,d=np.roll(P,1,0),P,np.roll(P,-1,0),np.roll(P,-2,0)
    return np.concatenate([.5*(2*b[i]+(c[i]-a[i])*t+(2*a[i]-5*b[i]+4*c[i]-d[i])*t**2+(3*b[i]-a[i]-3*c[i]+d[i])*t**3) for i in range(len(P))])
def pmask(P):
    im=Image.new('L',(W*2,H*2)); ImageDraw.Draw(im).polygon([tuple(p*2) for p in np.asarray(P,float)],fill=255)
    return np.asarray(im.resize((W,H),1))>127
bodyC=spline(F['body']); bodyM=pmask(bodyC)
fins={k:pmask(spline(v['poly'],6) if v.get('round') else v['poly'])&art for k,v in F['fins'].items()}
for k in fins:
    l,n=ndi.label(fins[k]); 
    if n>1: fins[k]=l==1+np.argmax(ndi.sum(fins[k],l,range(1,n+1)))
def nearfill(img,known):
    i=ndi.distance_transform_edt(~known,return_distances=False,return_indices=True); return img[i[0],i[1]]
# ---------- 2 icon camera; world x forward, y up, z = near side
if mode=='relief': F=dict(F,yaw=90,pitch=0,tailpt=None,init=(180,185,146,120),origin=(308,232),taper=.3)
ya,pi_,ro=[np.radians(F[k]) for k in('yaw','pitch','roll')]
def camera(yaw,pitch,roll,sgn=1):
    # yaw: 0 = nose at the viewer, 90 = profile facing right.  columns = images of x,y,z ; rows = u right, v up, d to viewer
    s,c=np.sin(yaw),np.cos(yaw); cp,s_p=np.cos(pitch),np.sin(pitch)
    R=np.array([[s,0,-c],[-c*s_p,cp,-s*s_p],[c*cp,s_p,s*cp]])
    r=np.array([[np.cos(roll),-np.sin(roll),0],[np.sin(roll),np.cos(roll),0],[0,0,1]])
    return r@R
C=camera(ya,pi_,ro); O=np.array(F['origin'],float)       # image px of world origin
def proj(X): q=X@C.T; return np.stack([O[0]+q[...,0],O[1]-q[...,1]],-1),q[...,2]
def unproj_plane(px,p0,nrm):
    a=(px[:,0]-O[0])[:,None]*C[0]+(O[1]-px[:,1])[:,None]*C[1]
    t=((p0-a)@nrm)/(C[2]@nrm); return a+t[:,None]*C[2]
# ---------- 3 symmetric body: start shape, then fit to the drawn outline
NX,NT=30,44
th=np.arange(NT)*2*np.pi/NT; ph=np.linspace(0,np.pi,NX+1)
S=np.array([[np.cos(p),np.sin(p)*np.cos(t),np.sin(p)*np.sin(t)] for p in ph[1:-1] for t in th]+[[1,0,0],[-1,0,0]])  # unit dirs; theta 0=top
idx=lambda i,j:(i-1)*NT+j%NT; nose,tail=len(S)-2,len(S)-1; T=[]
for j in range(NT):
    T.append((nose,idx(1,j+1),idx(1,j))); T.append((tail,idx(NX-1,j),idx(NX-1,j+1)))
    for i in range(1,NX-1): T+= [(idx(i,j),idx(i,j+1),idx(i+1,j)),(idx(i,j+1),idx(i+1,j+1),idx(i+1,j))]
T=np.array(T); a_f,a_b,h,w=F['init']
if mode=='relief': w=h
V=S*np.array([1,h,w]); V[:,0]=np.where(S[:,0]>0,S[:,0]*a_f,S[:,0]*a_b)
taper=np.clip(-S[:,0],0,1)**2*F.get('taper',.0); V[:,1:]*=(1-taper)[:,None]
mir=np.array([idx(i,-j) for i in range(1,NX) for j in range(NT)]+[nose,tail])
N=len(V)
def normals(V):
    fn=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); n=np.zeros_like(V)
    for k in range(3): np.add.at(n,T[:,k],fn)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
if (normals(V)*V).sum()<0: T=T[:,[0,2,1]]
# half-space unknowns: vert i -> free var
own=np.where(S[:,2]>1e-9,1,np.where(S[:,2]<-1e-9,-1,0)); r,c,v=[],[],[]
for i in range(N):
    b=i if own[i]>=0 else mir[i]
    for k in range(3):
        if k==2 and own[i]==0: continue
        r.append(3*i+k);c.append(3*b+k);v.append(-1. if (k==2 and own[i]<0) else 1.)
M=sp.csr_matrix((v,(r,c)),(3*N,3*N))
E=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]); A=sp.csr_matrix((np.ones(len(E)),(E[:,0],E[:,1])),(N,N)); A=((A+A.T)>0).astype(float)
L=sp.diags(np.ones(N))-sp.diags(1/np.asarray(A.sum(1)).ravel())@A
L3=sp.kron(L@L,sp.eye(3))@M; I3=sp.eye(3*N)@M
d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.r_[bodyC,bodyC[:1]],axis=0),axis=1))]
tq=np.linspace(0,d[-1],160,endpoint=False); Q=np.stack([np.interp(tq,d,np.r_[bodyC[:,k],bodyC[0,k]]) for k in(0,1)],1)
tg=np.roll(Q,-1,0)-np.roll(Q,1,0); Qn=np.stack([tg[:,1],-tg[:,0]],1); Qn/=np.linalg.norm(Qn,axis=1,keepdims=True)
if ((Q-Q.mean(0))*Qn).sum()<0:Qn=-Qn
P2=np.array([C[0],-C[1]])
# symmetry stereo: a feature drawn on both sides gives its 3D place, a midline feature too
pins=[]
for (n_,f_) in F.get('pairs',[]):
    n_,f_=np.array(n_,float),np.array(f_,float); G=np.zeros((4,3)); G[:2]=P2; G[2:]=P2*[1,1,-1]
    X=np.linalg.lstsq(G,np.r_[n_-O,f_-O],rcond=None)[0]; pins.append(X); print('pair ->',X.round())
for m_ in F.get('mid',[]): X=unproj_plane(np.array([m_],float),np.zeros(3),np.array([0,0,1.]))[0]; pins.append(X); print('mid ->',X.round())
ntail=len(pins)
if F.get('tailpt'): pins.append(unproj_plane(np.array([F['tailpt']],float),np.zeros(3),np.array([0,0,1.]))[0])
V0=V.copy(); D=np.zeros(3*N)
for it in range(40):
    n=normals(V); p,_=proj(V); fc=n@C[2]; n2=np.stack([n@C[0],-(n@C[1])],1); n2/=np.linalg.norm(n2,axis=1,keepdims=True)+1e-9
    sg=fc>0; ed=E[sg[E[:,0]]!=sg[E[:,1]]]; rim=np.unique(ed)
    pairs=[]
    cost=((p[rim][:,None]-Q[None])**2).sum(2)+1.2e4*(1-n2[rim]@Qn.T)
    pairs+= [(rim[a],q) for q,a in enumerate(cost.argmin(0))]; pairs+= [(rim[a],q) for a,q in enumerate(cost.argmin(1))]
    rr,cc,vv,b=[],[],[],[]
    for (i,q) in pairs:
        g=Qn[q]@P2; k=len(b); rr+=[k]*3; cc+=[3*i,3*i+1,3*i+2]; vv+=list(g); b.append(Qn[q]@(Q[q]-O)-0)
    B=sp.csr_matrix((vv,(rr,cc)),(len(b),3*N)); cur=B@(V0.ravel()); wts=[(B,np.array(b)-cur,1.)]
    if pins and it>3 and mode!='relief':
        rr,vv=[],[]
        for kk,X in enumerate(pins):
            i=tail if kk==ntail else np.argmin(((V-X)**2).sum(1)*1.0 + 1e9*((own<0))) if abs(X[2])>1 else np.argmin(((V-X)**2).sum(1)+1e9*(own!=0))
            rr+=[3*i,3*i+1,3*i+2]; vv+=list(X-V0[i])
        wts.append((sp.csr_matrix((np.ones(len(rr)),(range(len(rr)),rr)),(len(rr),3*N)),np.array(vv),3.))
    lam=F.get('stiff',60.)*(.88**it)+3.
    K=lam*(L3.T@L3)*4+(I3.T@sp.diags(np.tile([1e-3,1e-3,F.get("zw",.03)],N))@I3)+1e-7*sp.eye(3*N); y=np.zeros(3*N)
    for (B_,b_,w_) in wts: BM=B_@M; K=K+w_*(BM.T@BM); y+=w_*(BM.T@b_)
    D=sla.spsolve(K.tocsc(),y); V=V0+(M@D).reshape(-1,3)
if F.get('wedge'):   # profile icons: depth is free, so sharpen the snout until the drawn mouth ends meet at the middle
    cw=unproj_plane(bodyC,np.zeros(3),np.array([0,0,1.])); V=V.copy(); fx=np.zeros(N)
    for i in range(N):   # how far ahead of this point the drawn front edge is
        y0,y1=cw[:,1],np.roll(cw[:,1],-1); x0,x1=cw[:,0],np.roll(cw[:,0],-1); q=(y0<=V[i,1])!=(y1<=V[i,1])
        fx[i]=(x0+(V[i,1]-y0)/(y1-y0+1e-9)*(x1-x0))[q].max() if q.any() else V[i,0]
    lim=F['wedge']*np.clip(fx-V[:,0],0,None)+3; z_=np.abs(V[:,2]); fr=np.clip((S[:,0]+.1)/.3,0,1)
    V[:,2]=np.sign(V[:,2])*np.where(z_>0,z_*(1+fr*(z_/lim)**3)**(-1/3),0)
Vb=V; nb=normals(V)
p,_=proj(V); im=Image.new('L',(W,H)); dr=ImageDraw.Draw(im)
for t in T: dr.polygon([tuple(p[i]) for i in t],fill=255)
mm=np.asarray(im)>0; print('silhouette IoU',(mm&bodyM).sum()/(mm|bodyM).sum(),'size l,h,w',np.ptp(V,axis=0).round(), round(time.time()-t0,1),'s')
# ---------- 4 paint the body chart (rings x angle)
RS=1024; TS=1024
grid=np.zeros((NX+1,NT+1,3)); ng=np.zeros_like(grid)
for i in range(1,NX):
    for j in range(NT+1): grid[i,j]=V[idx(i,j)]; ng[i,j]=nb[idx(i,j)]
grid[0]=V[nose];grid[-1]=V[tail];ng[0]=nb[nose];ng[-1]=nb[tail]
si,ti=np.meshgrid((np.arange(RS)+.5)/RS*NX,(np.arange(TS)+.5)/TS*NT,indexing='ij')
smp=lambda G:np.stack([ndi.map_coordinates(G[...,k],[si,ti],order=1) for k in range(3)],-1)
tp,tn=smp(grid),smp(ng); tn/=np.linalg.norm(tn,axis=2,keepdims=True)
def look(img,q,o=1): return np.stack([ndi.map_coordinates(img[...,k],[q[...,1],q[...,0]],order=o,mode='nearest') for k in range(img.shape[2])],-1)
uv,_=proj(tp); face=tn@C[2]
cover=np.zeros((H,W),bool)
for k in fins:
    if F['fins'][k]['on']!='mid' or F['fins'][k].get('covers'): cover|=ndi.binary_dilation(fins[k],iterations=2)
good=ndi.binary_erosion(bodyM&art,iterations=F.get('inset',2))&~cover
okm=look(good[...,None].astype(float),uv,1)[...,0]>.98
for (pp,src) in F.get('patch',[]):
    q=pmask(pp); rgb=rgb.copy(); rgb0=rgb; rgb[q]=rgb[src[1],src[0]]; good=good|ndi.binary_erosion(q,iterations=1)
okm=look(good[...,None].astype(float),uv,1)[...,0]>.98
base=look(nearfill(rgb,ndi.binary_erosion(bodyM&art,iterations=1)),uv)
conf=np.where(okm,np.clip((face-.1)/.25,0,1),0)
mirt=lambda X:X[:,::-1]; near=ti<NT/2
if mode in('mirror','relief'):
    col=np.where(near[...,None],base,mirt(base)); cf=np.where(near,conf,mirt(conf))
else:  # own paint where the icon shows it, mirrored elsewhere
    cm=mirt(conf); a=np.where(near,conf,np.clip((face-F.get('fthr',.12))/.12,0,1)*okm); 
    a=ndi.gaussian_filter(a,2); a=np.where(near,np.where(conf>0,1,0),a); 
    s_=a+(1-a)*np.where(cm>0,1,0); wa=np.where(a>0,a,0); wb=(1-wa)*(cm>0); tot=wa+wb
    col=(base*wa[...,None]+mirt(base)*wb[...,None])/np.maximum(tot,1e-6)[...,None]; cf=np.clip(tot,0,1)*(np.maximum(wa*(conf>0),wb)>0)
known=cf>.02
# fill unseen paint around each ring, so stripes run on round the fish
cx=np.arange(TS)
for i in range(RS):
    k=np.where(known[i])[0]
    if len(k)>8 and len(k)<TS:
        ks=np.r_[k-TS,k,k+TS]
        for q in range(3):
            # colours just inside the known edge
            col[i,~known[i],q]=np.interp(cx[~known[i]],ks,np.tile(col[i,k,q],3))
rowok=known.sum(1)>8
if not rowok.all():
    ii=ndi.distance_transform_edt(~rowok,return_distances=False,return_indices=True)[0]
    for i in np.where(~rowok)[0]:
        col[i]=np.median(col[ii[i]],0) if i>RS/2 else col[ii[i]]
bl=ndi.gaussian_filter(col,tuple(F.get('fillblur',(3,3)))+(0,),mode=('nearest','wrap','nearest')); m=ndi.gaussian_filter((~known).astype(float),1.5)[...,None]
tex=np.clip(col*(1-m)+bl*m,0,1); Image.fromarray((tex*255).astype('u1')).save(f'{name}_body_{mode}.png')
parts=[dict(V=V,T=T,kind='sph',S=S,tex=tex)]
hs=np.clip((S[:,0]+1.02)/.02,0,1); pz=proj(V*[1,1,0])[0].round().astype(int)
rootm=np.zeros((H,W),bool)
for k in fins:
    if F['fins'][k]['on']=='mid': rootm|=ndi.binary_dilation(fins[k],iterations=5)
inr=rootm[np.clip(pz[:,1],0,H-1),np.clip(pz[:,0],0,W-1)]&(np.abs(S[:,2])<.3); 
Vh=V+nb*(F['hull']*hs)[:,None]; Vh[:,2]=np.where(own>0,np.maximum(Vh[:,2],0),np.where(own<0,np.minimum(Vh[:,2],0),0)); parts.append(dict(V=Vh,T=T,kind='flat',col=np.array(F['ink'])/255,hull=1))
# ---------- 5 fins: cut, fill, lay on their plane, thin puff
for k,f in F['fins'].items():
    m0=fins[k]; ext=m0|(ndi.binary_dilation(m0,iterations=f.get('root',22))&bodyM)&~ndi.binary_dilation(art&~m0&~bodyM,iterations=1) if f['on']=='mid' or f.get('ext') else m0
    if f.get('clip') is not None: ext&=pmask(f['clip'])
    layer=nearfill(art_rgb,ndi.binary_erosion(m0,iterations=1)); dist=ndi.distance_transform_edt(np.pad(ext,1))[1:-1,1:-1]
    step=f.get('step',7); im=Image.fromarray((ext*255).astype('u1'))
    # trace: march round boundary by angle-free nearest ordering
    er=ext&~ndi.binary_erosion(ext); yy,xx=np.where(er); B=np.stack([xx,yy],1).astype(float); keep=[]
    order=np.arange(len(B)); tree=cKDTree(B); alive=np.ones(len(B),bool)
    for i in order:
        if alive[i]: keep.append(B[i]); alive[tree.query_ball_point(B[i],step*.8)]=False
    g=np.stack(np.meshgrid(np.arange(0,W,step*1.8),np.arange(0,H,step*1.8)),-1).reshape(-1,2)
    gi=g.astype(int); g=g[dist[gi[:,1],gi[:,0]]>step*.9]
    pt=np.r_[np.array(keep),g]; tri=Delaunay(pt).simplices; ce=pt[tri].mean(1); ci=ce.round().astype(int); tri=tri[ext[ci[:,1],ci[:,0]]]
    pi2=pt.astype(int); th_=f.get('thick',5)*np.sqrt(np.clip(dist[pi2[:,1],pi2[:,0]]-1,0,25)/25)
    if f['on']=='mid': p0,nr=np.zeros(3),np.array([0,0,1.])
    else:
        a,b=[np.array(x,float) for x in f['span']]; nr=np.cross(a,b); nr/=np.linalg.norm(nr)
        r0=np.array(f['at'],float); pv,dv=proj(Vb); vis=np.where((nb@C[2]>.05))[0] if not f.get('far') else np.where(Vb[:,2]<-5)[0]
        i=vis[np.argmin(((pv[vis]-r0)**2).sum(1))]; p0=Vb[i]-nb[i]*f.get('sink',4)
        if f.get('lift'): p0=p0+C[2]*f['lift']
    X=unproj_plane(pt,p0,nr); off=th_[:,None]*nr; nn=len(pt)

    Vf=np.r_[X+off,X-off]; Tf=np.r_[tri,tri[:,::-1]+nn]; uvf=np.r_[pt,pt]
    parts.append(dict(V=Vf,T=Tf,kind='uv',uv=uvf,tex=layer))
    if f['on']=='pair': parts.append(dict(V=Vf*[1,1,-1]+np.array([0,0,f.get('farsink',0)]),T=Tf[:,::-1],kind='uv',uv=uvf,tex=layer,far=1))
print('triangles',{'body':len(T),'hull':len(T),'fins':sum(len(q['T']) for q in parts[2:])},'fins parts',len(parts)-2)
# ---------- 6 rasterise
def render(R,size,scale,ctr=None,bgc=(.89,.95,.98),ss=2,o=None):
    w_,h_=size[0]*ss,size[1]*ss; z=np.full((h_,w_),-1e9); im=np.tile(np.array(bgc),(h_,w_,1)); sc=scale*ss
    if o is None:
        A_=np.concatenate([q['V'] for q in parts])@R.T; o=(-(A_[:,0].max()+A_[:,0].min())/2*sc+w_/2,(A_[:,1].max()+A_[:,1].min())/2*sc+h_/2)
    else: o=(o[0]*sc,o[1]*sc)
    for q in parts:
        X=q['V']@R.T; x=o[0]+X[:,0]*sc; y=o[1]-X[:,1]*sc; d_=X[:,2]
        for t in q['T']:
            x0,x1,x2=x[t];y0,y1,y2=y[t]; ar=(x1-x0)*(y2-y0)-(x2-x0)*(y1-y0)
            if abs(ar)<1e-6: continue
            if q.get('hull') and ar<0: continue    # screen y is down: ar<0 is front facing
            if q['kind']=='sph' and ar>0: continue
            a,b=max(int(min(x0,x1,x2)),0),min(int(max(x0,x1,x2))+2,w_); c_,e=max(int(min(y0,y1,y2)),0),min(int(max(y0,y1,y2))+2,h_)
            if a>=b or c_>=e: continue
            gx,gy=np.meshgrid(np.arange(a,b)+.5,np.arange(c_,e)+.5)
            l1=((gx-x0)*(y2-y0)-(x2-x0)*(gy-y0))/ar; l2=((x1-x0)*(gy-y0)-(gx-x0)*(y1-y0))/ar; l0=1-l1-l2
            ins=(l0>=-1e-4)&(l1>=-1e-4)&(l2>=-1e-4)
            if not ins.any(): continue
            dd=l0*d_[t[0]]+l1*d_[t[1]]+l2*d_[t[2]]-(3 if q.get('hull') else 0); ins&=dd>z[c_:e,a:b]
            if not ins.any(): continue
            L_=np.stack([l0[ins],l1[ins],l2[ins]],1); gy_,gx_=np.where(ins); gy_+=c_;gx_+=a; z[gy_,gx_]=dd[ins]
            if q['kind']=='flat': im[gy_,gx_]=q['col']; continue
            if q['kind']=='uv':
                u=L_@q['uv'][t]; c1=[u[:,1],u[:,0]]
            else:
                s=L_@q['S'][t]; s/=np.linalg.norm(s,axis=1,keepdims=True)
                c1=[np.arccos(np.clip(s[:,0],-1,1))/np.pi*RS-.5,(np.arctan2(s[:,2],s[:,1])%(2*np.pi))/(2*np.pi)*TS-.5]
            im[gy_,gx_]=np.stack([ndi.map_coordinates(q['tex'][...,k],c1,order=1,mode='nearest') for k in range(3)],-1)
    return Image.fromarray((np.clip(im,0,1)*255).astype('u1')).resize(size,3)
bg=Image.new('RGBA',(W,H),(227,242,250,255)); bg.alpha_composite(Image.open(f'/home/user/bait-and-ride/assets/art/icons/{name}.png').convert('RGBA'))
r=np.radians; ic=render(C,(W,H),1.,o=O); ic.save(f'{name}_iconview_{mode}.png')
# measured difference inside the art
A1=np.asarray(ic).astype(float)/255; print('mean abs colour diff inside art',np.abs(A1-art_rgb)[art].mean().round(4),'pixels off by >.15:',(np.abs(A1-art_rgb).max(2)[art]>.15).mean().round(3))
cell=(520,460); sheet=Image.new('RGB',(cell[0]*3,(cell[1]+22)*2),(227,242,250)); dr=ImageDraw.Draw(sheet)
vs=[('ICON',None),(f'MODEL at icon angle (yaw {F["yaw"]})',ic),('side',(90,0)),('front',(0,5)),('back three-quarter (far side)',(-140,12)),('from above',(60,55))]
Z=F.get('zoom',.75)
for i,(lb,vw) in enumerate(vs):
    x,y=i%3*cell[0],i//3*(cell[1]+22)
    if vw is None: q=bg.convert('RGB')
    elif isinstance(vw,Image.Image): q=vw
    else: q=render(camera(r(vw[0]),r(vw[1]),0),cell,Z)
    sheet.paste(q,(x+(cell[0]-q.width)//2,y+22+(cell[1]-q.height)//2)); dr.text((x+8,y+5),lb,fill=0,font=ImageFont.load_default(15))
sheet.save(f'{name}_{mode}.png'); sheet.save(f'{name}.png') if len(sys.argv)>3 else 0; print(round(time.time()-t0,1),'s')
