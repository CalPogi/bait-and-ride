# Runs the menu pages outside Studio on a small stand-in for Roblox's API (mock.luau) and
# writes shots.json, which shoot.js turns into pictures. See Brain/Workflow/Preview UI without Studio.md.
#   LUAU=path/to/luau python3 run.py [full 1|0] [without new art 1|0] [draws restricted true|false] [w] [h]
import json,re,os,subprocess,sys
PAGE=os.environ.get('PAGE','store') # the script: store.luau, pets.luau ...
R=os.path.realpath(__file__+'/../../..')+'/'; G=R+'game/src/'; HERE=R+'tools/ui-preview/'
full,noart,restrict,vw,vh=(sys.argv[1:]+['1','0','false','1672','941'][len(sys.argv)-1:])
W=json.load(open('widths.json')) if os.path.exists('widths.json') else {}
man={m['name']:R+m['path'] for m in json.load(open(R+'assets/art/ui/layers-manifest.json'))}
q=lambda s:json.dumps(s,ensure_ascii=False)
mods={'client/Audio','client/Sounds','client/Ui/Canvas','client/Ui/Kit','client/Ui/Layers','client/Ui/Icons','client/Ui/Theme','shared/Types','shared/Util/Format','shared/Remotes'}
todo=['client/Screens/'+n for n in {'store':['Store'],'menus':['Shop','Surf','Rebirth','Daily','Index'],'play':['Settings','Reveal'],'pets':['Draws','Pets','Events','Bag'],'pages':['Bag','Tank','Rewards','Leaderboards']}.get(PAGE,[])]
if PAGE in ('play','bar'): todo+=['client/Ui/HudParts','shared/Data/Weather','shared/Data/Fish']
while todo: # a screen brings along every module it asks for
    m=todo.pop(); mods.add(m)
    for up,rest in re.findall(r'require\((ReplicatedStorage|script)((?:\.\w+)+)\)',open(G+m+'.luau').read()):
        at=[] if up!='script' else m.split('/')
        for part in rest[1:].split('.'): at=at[:-1] if part=='Parent' else at+[part[0].lower()+part[1:] if part=='Shared' else part]
        d='/'.join(at)
        if d not in mods and d not in todo and os.path.exists(G+d+'.luau') and not d.startswith('client/Actions'): todo.append(d)
src=open(HERE+'mock.luau').read()
out='local WIDTH={'+','.join(f'[{q(k)}]={v}' for k,v in W.items())+'}\nlocal VW,VH,FULL,RESTRICT='+f'{vw},{vh},{"true" if full=="1" else "false"},{restrict}\nlocal path\n'+src
names=re.findall(r'\["([^"]+)"\] = \{\s*id = "rbxassetid://(\d+)"',open(G+'client/Ui/Layers.luau').read())
ids={}
for n,i in names: ids.setdefault(i,man.get(n) or R+f'assets/art/icons/{n}.png')
for m in sorted(mods):
    s=open(G+m+'.luau').read(); s=re.sub(r'^export type','type',s,flags=re.M).replace('--!strict','')
    if m.endswith('Layers') and noart=='0':
        add=''
        from PIL import Image
        for n in ['bg-spirits','bg-rods','bg-boards','bg-sky','rope-frame','fx-draws']:
            p=R+f'assets/art/ui/draws/{n}.png'; w,h=Image.open(p).size; k=min(1,1024/max(w,h)); w,h=round(w*k),round(h*k)
            add+=f'Layers[{q(n)}]={{id={q(n)},w={w},h={h},o={{0,0,{w},{h}}}}}\n'; ids[n]=p
        s=s.replace('return Layers',add+'return Layers')
    if m.endswith('Layers'): # the pictures as they are in the repo, uploaded or not
        add=''
        for e in json.load(open(R+'assets/art/ui/layers-manifest.json')):
            n=e['name']; add+=f'Layers[{q(n)}]={{id={q(n)},w={e["w"]},h={e["h"]},o={{{",".join(map(str,e["o"]))}}}}}\n'; ids[n]=R+e['path']
        s=s.replace('return Layers',add+'return Layers')
    if m=='shared/Types': s='return {}'
    out+=f'MODS[{q(m)}]=function(script)\n{s}\nend\n'
out+=open(HERE+PAGE+'.luau').read()
open('all.luau','w').write(out)
r=subprocess.run([os.environ.get('LUAU','luau'),'all.luau'],capture_output=True,text=True)
shots={}
for l in r.stdout.splitlines():
    if l.startswith('SHOT'): _,n,j=l.split('\t',2); shots[n]=json.loads(j)
    else: print(l[:300])
print(r.stderr[:1500])
json.dump({'shots':shots,'ids':ids,'vw':int(vw),'vh':int(vh)},open('shots.json','w'))
print(list(shots))
