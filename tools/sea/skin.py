# python tools/sea/skin.py : turns the calculated breaking wave (breaking.npz, from breaking.py) into the game's grid,
# game/src/shared/Data/WaveSkin.luau. One slice along the crest is one moment of the calculation: the break runs along the
# crest at the ride's speed, so a place q studs behind it is q / RUN seconds older. Up to the moment the lip lands all is
# calculated; the white water after that is drawn (CLOSE, FOAM, LOW).
import os,re,sys,numpy as np
D=os.path.dirname(os.path.abspath(__file__));P=D+'/../../game/src/shared/Data/WaveSkin.luau'
H,TALL,LOW,RUN,G=60,1.35,-.25,78,9.81/.28   # crest height in studs; trough to top and the trough, in crest heights
src=open(D+'/skin-drawn.luau').read();num=lambda n:np.array([float(v) for v in re.search(r'\b'+n+r' = \{(.*?)\}',src,re.S).group(1).split(',') if v.strip()])
Ko,FLAT,Qo,Fo=num('K'),num('FLAT'),num('Q'),num('FOAM');on=np.nonzero(FLAT>1e8)[0];Fo=Fo.reshape(len(Qo),len(Ko))
# the columns on the wave: close together from the lip down through the hollow of the tube, where it bends most
ks=np.concatenate([[0,1.6,3.1,4.5,5.6,6.5,7.2,7.65],np.arange(8,12.3,.25),[12.75,13.25,13.8,14.4,15,15.5,16]]);assert len(ks)==len(on)
K=Ko.copy();K[on]=ks
ease=lambda a,b,x:(lambda u:u*u*(3-2*u))(np.clip((x-a)/(b-a),0,1))
r=np.load(D+'/breaking.npz');t,z,N=r['t'],r['z'],r['z'].shape[1];T=len(t)
S=TALL/(z.imag.max()-z.imag.min());y0=z.imag.min();sec=np.sqrt(S*H/G)   # crest heights and seconds for one unit
e=np.arange(N)*2*np.pi/N;ee=np.concatenate([e-2*np.pi,e,e+2*np.pi]);zz=np.concatenate([z-2*np.pi,z,z+2*np.pi],1)
fine=np.linspace(-np.pi,3*np.pi,8*N);from scipy.interpolate import CubicSpline
Z=CubicSpline(ee,zz,axis=1)(fine)
# the crest, followed from the first moment
ic=np.array([np.argmax(np.where((fine>-1)&(fine<2*np.pi-1),w.imag,-9)) for w in Z]);cx=np.array([w[i].real for w,i in zip(Z,ic)])
over=np.array([np.diff(w.real).min()<0 for w in Z]);tv=t[np.argmax(over)]
c=np.polyfit(t[(t>tv-.9)],cx[t>tv-.9],1)[0];sm=np.convolve(np.pad(cx,8,mode='edge'),np.ones(17)/17,'valid');v=np.argmax(over)
x0=np.where(t<tv,sm,sm[v]+c*(t-tv))
# the lip's edge: the water that ends up at its tip; while the lip is still forming, its nose (the point furthest forward);
# before that the top of the face
def bend(w):
    d=np.gradient(w);k=-(np.imag(np.conj(d)*np.gradient(d))/np.abs(d)**3);return np.convolve(k,np.hanning(21)/10,'same')
w=Z[-1];A=np.cumsum(np.abs(np.gradient(w)));a=ic[-1];m=(A>A[a]+.3)&(A<A[a]+1.6);it=np.argmax(np.where(m,bend(w),-99));tip=np.zeros(T)
for n,w in enumerate(Z):
    A=np.cumsum(np.abs(np.gradient(w)));q=(t[n]-tv)*sec*RUN;x=w.real[ic[n]:ic[n]+2*N];m=np.argmax(np.maximum.accumulate(x)-x)   # the deepest place of the hollow
    top=A[np.argmax(w.real>x0[n]+.3/S)];nose=A[ic[n]+np.argmax(x[:m+1])] if m else top
    u,v=ease(60,175,q),ease(-5,70,q);tip[n]=(top*(1-v)+nose*v)*(1-u)+A[it]*u   # all measured along the water from its far end
tip=np.convolve(np.pad(tip,4,mode='edge'),np.ones(9)/9,'valid')
print('tip',tip[::10].round(2),'tv',tv,'c',c*np.sqrt(S*H*G),'studs/s; lands q',(t[-1]-tv)*sec*RUN)
rows=[]   # for every moment: x, y, label at each k
for n,w in enumerate(Z):
    X=(w.real-x0[n])*S;Y=(w.imag-y0)*S+LOW;L=(fine-x0[n])*S;arc=np.cumsum(np.abs(np.gradient(w)))*S;a=tip[n]*S
    b0=arc[np.argmin(np.abs(X[:ic[n]]+3.4))];f0=arc[len(X)-1-np.argmin(np.abs(X[::-1]-3.3))]
    face=(arc>=a)&(arc<=f0);turn=np.abs(np.convolve(bend(w),np.ones(41)/41,'same'))[face]   # closer together where it bends
    G=np.cumsum(np.gradient(arc[face])*(1/(f0-a)+1.5*turn/S/np.pi));G-=G[0]
    want=np.where(ks<=8,a-(a-b0)*np.maximum(1-ks/8,0)**1.5,np.interp((np.maximum(ks-8,0)/8)**1.25,G/G[-1],arc[face]))
    X,Y,L=(np.interp(want,arc,q) for q in(X,Y,L))
    Y*=ease(-3.4,-1.6,X)*(1-ease(1.7,3.3,X))    # level with the sea at both ends
    rows.append((X,Y,L))
rows=np.array(rows);last=rows[-1]
old=dict(close=[[-3.4,0],[-2.5,.08],[-1.75,.24],[-1.12,.46],[-.65,.65],[-.1,.77],[.4,.72],[.9,.5],[1.25,.02],[1.02,.33],[.62,.52],[.2,.55],[-.1,.44],[-.12,.25],[.12,.08],[.9,.01],[3.3,0]],
 foam=[[-3.4,0],[-2.5,.07],[-1.75,.17],[-1.12,.28],[-.6,.38],[-.1,.43],[.4,.42],[.95,.34],[1.38,.2],[1.5,.15],[1.6,.1],[1.7,.06],[1.82,.035],[2.0,.02],[2.2,.01],[2.6,.004],[3.3,0]],
 low=[[-3.4,0],[-2.5,.05],[-1.75,.13],[-1.12,.24],[-.66,.34],[-.3,.4],[-.1,.425],[0,.43],[.12,.425],[.28,.40],[.46,.35],[.68,.27],[.95,.18],[1.3,.1],[1.8,.04],[2.4,.01],[3.3,0]])
land=(t[-1]-tv)*sec*RUN;first=(t[int(T*.22)]-tv)*sec*RUN
def drawn(n):
    a=np.array(old[n]);x,y=(np.interp(ks,range(17),a[:,i]) for i in(0,1));x=x+.75*ease(-1,.5,x)*(1-ease(1.7,3.3,x));return np.array([x,y,last[2]])
keys=[(land,last),(land+62,drawn('close')),(land+130,drawn('foam')),(land+330,drawn('low')),(9999,drawn('low'))]
def at(q):
    if q<=land:
        s=np.clip(max(q,first)/(sec*RUN)+tv,t[0],t[-1]);i=min(T-2,np.searchsorted(t,s,'right')-1);u=(s-t[i])/(t[i+1]-t[i]);o=rows[i]*(1-u)+rows[i+1]*u
        o=o.copy();o[1]*=1-.3*ease(first,first-500,q);return o
    for (a,A),(b,B) in zip(keys,keys[1:]):
        if q<=b:u=ease(a,b,q);return A*(1-u)+B*u
# the rows: 7.5 studs apart where it throws and closes, wider and wider outside
mid=np.arange(-82.5,land+70,7.5);mid-=mid[np.argmin(abs(mid))]
left,right=[mid[0]],[mid[-1]];g=7.5
while left[-1]>-3500:g=min(g*1.17,420);left.append(left[-1]-g)
g=7.5
while right[-1]<2000:g=min(g*1.17,280);right.append(right[-1]+g)
Q=np.concatenate([left[:0:-1],mid,right[1:]]);W=np.array([at(q) for q in Q])
X=np.tile(FLAT,(len(Q),1));Y=np.zeros_like(X);LAB=np.zeros_like(X);X[:,on],Y[:,on],LAB[:,on]=W[:,0],W[:,1],W[:,2]
qo=np.interp(Q,[-4000,-62,0,land*.5,land,land+62,land+130,land+330,3000],[-4000,-62,-8,20,42,150,240,420,1900])
FO=np.zeros_like(X);FO[:,on]=[np.interp(ks,Ko[on],[np.interp(q,Qo,Fo[:,i]) for i in on]) for q in qo]
# the stretch of wall a board can ride: from the foot (10 degrees steep) up to where it leans over the rider
lo,hi=[],[]
for w in W:
    dx,dy=np.gradient(w[0]),np.gradient(w[1]);ang=np.degrees(np.arctan2(-dy,dx));f=ks>=8   # 0 flat, 90 upright, more: overhead
    ang[ang<-90]+=360
    j=[i for i in np.nonzero(f)[0] if ang[i]>=10];l=max(j) if j else len(ks)-6
    u=l;edge=18+48*ease(-70,-15,q);steep=False   # by the rider the wall ends where the face tips over into the shelf under the crest
    while u-1>=0 and ks[u-1]>=8.3 and ang[u-1]<122 and ang[u-1]>(edge if steep else 18):u-=1;steep=steep or ang[u]>edge+8
    lo.append(ks[l]);hi.append(ks[u])
sm=lambda a:np.convolve(np.pad(np.array(a),8,mode='edge'),np.hanning(19)[1:-1]/np.hanning(19).sum(),'valid')
lo,hi=sm(lo),sm(hi)
if __name__=='__main__':
    f=lambda a:'{ '+', '.join('%g'%round(float(v),4) for v in np.ravel(a)).replace('1e+09','1e9')+' }'
    open(P,'w').write(f'''-- made by tools/sea/skin.py from a calculated breaking wave (tools/sea/breaking.py): the big wave as a grid. Q: along the crest (studs, + is where
-- it has broken; also time, {RUN} studs a second); K: 0 to 8 up the back, 8 is the lip's edge, 8 to 16 down the open face; FLAT: fixed distance from the
-- crest, or 1e9 on the wave. X, Y: for a wave of height 1 (Y goes below 0: the water drawn down in front). LABEL: where that water was at rest, from
-- the crest, same unit. LOW, HIGH: the k of the foot and the top of the wall a board can ride, by Q. LANDS: the q where the lip lands. FOAM: 0 to 1.
-- stylua: ignore
return {{
	LANDS = {land:.1f},
'''+''.join(f'\t{n} = {f(v)},\n' for n,v in dict(Q=Q,K=K,FLAT=FLAT,LOW=lo,HIGH=hi,X=X,Y=Y,LABEL=LAB,FOAM=FO).items())+'}\n')
    import matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as p
    fg,ax=p.subplots(8,2,figsize=(15,22));print(len(Q),'rows; first',first)
    for a,q in zip(ax.ravel(),[-500,-200,-120,-60,-30,0,30,60,90,110,land-5,land+20,land+50,land+90,land+180,land+500]):
        o=at(q);a.plot(o[0],o[1],'.-');a.plot(o[0][on==on[ks==8]],o[1][ks==8],'ro');i=np.argmin(abs(Q-q))
        for k in(lo[i],hi[i]):a.plot(np.interp(k,ks,o[0]),np.interp(k,ks,o[1]),'g^')
        a.set_title('q %d'%q);a.set_aspect('equal');a.set_xlim(-3.5,3.5)
    p.savefig('/tmp/t/sim/skin.png',dpi=55,bbox_inches='tight')
