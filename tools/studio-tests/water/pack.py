# python pack.py OUT.rbxlx [--light] (needs numpy, pillow, zstandard; reads data/) : an empty place with the water test inside. Nothing in it needs an upload.
import zstandard,gzip,os,json,struct,base64,sys,numpy as np
from PIL import Image
from xml.sax.saxutils import escape
out=os.path.abspath(sys.argv[1]);here=os.path.dirname(os.path.abspath(__file__));light='--light' in sys.argv;src=open(os.path.join(here,'water-light.client.luau' if light else 'water.client.luau'),encoding='utf8').read();os.chdir(os.path.join(here,'data'))
A=json.load(gzip.open('probe.json.gz','rt'));D={}
S=json.load(gzip.open('sheets-light.json.gz' if light else 'sheets.json.gz','rt'))
for n,s in S.items():
    v=np.array(s['V'],dtype='f4');D['sheet'+n]=np.concatenate([np.array([len(s['QS']),len(s['KS'])],'f4'),np.array(s['QS'],'f4'),np.array([k[0] for k in s['KS']],'f4'),np.array([1e9 if k[1] is None else k[1] for k in s['KS']],'f4'),v[:,0],v[:,1],v[:,2]]).tobytes()
g=lambda n,sz=None:np.asarray(Image.open(n).resize((sz,sz),Image.LANCZOS) if sz else Image.open(n))
D['normal']=g('normal.png')[...,:3].tobytes()
if light:
    for l in '0C123T':D['look'+l]=g(f'look{l}.png',512 if l in 'C3' else None).tobytes()
else:
    D['white']=g('white.png').tobytes()
    for l in '0123T':D['foam'+l]=g(f'foam{l}.png').tobytes()
D['wakeA']=g('wake.png').tobytes();D['wakeW']=g('wakew.png').tobytes();D['puff']=g('puff.png').tobytes()
for k in('Ft','Bk','Lf','Rt','Up','Dn'):D['sky'+k]=np.asarray(Image.open(f'sky-{k}.png').convert('RGB').resize((32,32) if k=='Dn' else (384,384),Image.LANCZOS)).tobytes()
REC=49;fr=[];W=40;wk=b''
m=lambda e:[*e[0:3],*e[4:7],*e[8:11],*e[12:15]]
for a in A:
    r=a['G']['on'];b=a['big'];w=a['wake'] if r else None
    fr+= [1. if r else 0.,a['G']['z'],a['G']['t'],a['G']['ox'],b['lock'],a['O']['z'],a['O']['t'],a['O']['zc'],a['O']['h']/(.95+.05*np.sin(-1.26)),b['r0'],a['fov'],a['mist'] or 0,0.]+m(a['me'])+m(a['bd'])+m(a['cam'])
    rows=[];z=a['me'][14]
    if w:
        p=np.array(w['p']).reshape(-1,5,3);u=np.array(w['u']).reshape(-1,5,4);n=min(int(w['n']),len(p));ix=np.linspace(0,n-1,min(W,n)).astype(int)
        for i in ix:
            t=1-max(0,(u[i,0,2]-.8)/.2);c=p[i,2]
            for e in(0,2,4):q=c+(p[i,e]-c)*t;rows.append([q[0],q[1]+.25,q[2]-z])
            rows.append(u[i,0,0])
    n=len(rows)//4;flat=[]
    for i in range(n):
        for e in range(3):flat+=rows[i*4+e]
        flat.append(rows[i*4+3]-(a['me'][14]//26)*26)
    flat+= [0]*(W*10-len(flat));wk+=struct.pack('<h',n)+np.clip(np.array(flat)*16,-32760,32760).astype('<i2').tobytes()
# HH: crest height of the shore wave itself, not at one place
D['frames']=np.array([1/30,len(A),REC],'f4').tobytes()+np.array(fr,'f4').tobytes();assert len(fr)==len(A)*REC;D['wake']=wk
o=['<roblox version="4">'];N=[0]
def item(c,props,kids=''):N[0]+=1;return f'<Item class="{c}" referent="R{N[0]}"><Properties>{props}</Properties>{kids}</Item>'
st=lambda n,v:f'<string name="{n}">{escape(v)}</string>'
fold=''
for k,v in D.items():
    b=base64.b64encode(zstandard.ZstdCompressor(level=19).compress(v)).decode();fold+=item('Folder',st('Name',k),''.join(item('StringValue',st('Name',str(i+1))+st('Value',b[j:j+190000])) for i,j in enumerate(range(0,len(b),190000))))
o.append(item('Workspace','<bool name="StreamingEnabled">false</bool>'+st('Name','Workspace')))
o.append(item('Players','<bool name="CharacterAutoLoads">false</bool>'+st('Name','Players')))
o.append(item('Lighting',st('Name','Lighting')))
o.append(item('ReplicatedStorage',st('Name','ReplicatedStorage'),item('Folder',st('Name','WaterData'),fold)))
o.append(item('StarterPlayer',st('Name','StarterPlayer'),item('StarterPlayerScripts',st('Name','StarterPlayerScripts'),item('LocalScript',st('Name','WaterTest')+f'<ProtectedString name="Source"><![CDATA[{src}]]></ProtectedString>'))))
o.append('</roblox>');open(out,'w',encoding='utf8',newline='\n').write('\n'.join(o));print({k:len(v) for k,v in D.items()})
