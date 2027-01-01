# python tools/sea/light.py : which rows and columns of the wave's grid the light sea keeps
# (game/src/shared/Data/WaveLight.luau). Picks those from which the true surface is never far, strictest on the wall by the rider.
import os,re,numpy as np
s=open(os.path.dirname(os.path.abspath(__file__))+'/../../game/src/shared/Data/WaveSkin.luau').read()
g=lambda n:np.array([float(x) for x in re.search(r'\b%s = \{(.*?)\}'%n,s,re.S)[1].split(',')])
Q,K,F=g('Q'),g('K'),g('FLAT');nq,nk=len(Q),len(K);P=np.stack([g('X').reshape(nq,nk),g('Y').reshape(nq,nk)],-1)*60
on=np.nonzero(F>1e8)[0]
LANDS=float(re.search(r'LANDS = ([\d.]+)',s)[1]) # behind this the spray hides the white water: hardly any rows there
wc=np.where(K<7.6,.3,np.where(K<8,.7,np.where(K<12.3,1,.6)));wr=np.where(Q<-80,.45,np.where(Q<=120,1,np.where(Q<=LANDS+20,.3,0)))
def best(E,m):
    n=len(E);D=np.full((m,n),1e9);B=np.zeros((m,n),int);D[0,0]=0
    for k in range(1,m):
        for b in range(k,n):c=np.maximum(D[k-1,:b],E[:b,b]);B[k,b]=c.argmin();D[k,b]=c.min()
    p=[n-1]
    for k in range(m-1,0,-1):p.append(B[k,p[-1]])
    return D[m-1,n-1],p[::-1]
E=np.zeros((len(on),)*2)
for a in range(len(on)):
    for b in range(a+2,len(on)):
        p,q=P[:,on[a]],P[:,on[b]];d=q-p
        for i in on[a+1:b]:
            x=P[:,i];t=np.clip(((x-p)*d).sum(1)/np.maximum((d*d).sum(1),1e-9),0,1);E[a,b]=max(E[a,b],(np.linalg.norm(x-p-t[:,None]*d,axis=1)*wr)[Q<=150].max()*wc[i])
R=np.zeros((nq,nq))
for a in range(nq):
    for b in range(a+2,nq):
        for j in range(a+1,b):t=(Q[j]-Q[a])/(Q[b]-Q[a]);R[a,b]=max(R[a,b],(np.linalg.norm(P[j]-P[a]*(1-t)-P[b]*t,axis=1)*wc).max()*wr[j])
        if Q[b]-Q[a]>max(60,.55*max(abs(Q[a]),abs(Q[b]))):R[a,b]=max(R[a,b],5) # the swell needs some rows too
e,c=best(E,16);f,r=best(R,34);c=[int(on[i])+1 for i in c]
flat=[1,3,5,6]+[int(np.nonzero(F==v)[0][0])+1 for v in(215,252,296,410,575,840,1950)] # the flat sea beside it
c=sorted(c+flat);r=sorted([int(i)+1 for i in r if -2000<Q[i]<1900]+[int(np.argmin(abs(Q-1844)))+1]+[int(np.argmin(abs(Q-v)))+1 for v in(-400,-186,308)]) # the crest far ahead bends there, and the white water ends near the last
print('columns off by',e.round(2),'rows off by',f.round(2),'studs;',len(r),'x',len(c),'points')
w=lambda a:', '.join(map(str,a))
open(os.path.dirname(os.path.abspath(__file__))+'/../../game/src/shared/Data/WaveLight.luau','w').write(f"""-- made by tools/sea/light.py: the rows and columns of WaveSkin that the light sea keeps
return {{
	ROWS = {{ {w(r)} }},
	COLUMNS = {{ {w(c)} }},
}}
""")
