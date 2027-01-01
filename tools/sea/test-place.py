# python tools/sea/test-place.py OUT.rbxlx : an empty place that runs the game's own sea modules (game/src/client/Sea, shared/SeaShape). Needs only Python.
import os,sys
from xml.sax.saxutils import escape
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'));N=[0]
rd=lambda p:open(os.path.join(R,p),encoding='utf8').read()
def item(c,name,props='',kids=''):N[0]+=1;return f'<Item class="{c}" referent="R{N[0]}"><Properties><string name="Name">{escape(name)}</string>{props}</Properties>{kids}</Item>'
src=lambda s:'<ProtectedString name="Source">'+escape(s)+'</ProtectedString>'
def tree(d,name):
    kids='';own=None
    for f in sorted(os.listdir(os.path.join(R,d))):
        p=d+'/'+f
        if os.path.isdir(os.path.join(R,p)):kids+=tree(p,f)
        elif f=='init.luau':own=rd(p)
        elif f.endswith('.luau'):kids+=item('ModuleScript',f[:-5],src(rd(p)))
    return item('ModuleScript',name,src(own),kids) if own else item('Folder',name,'',kids)
S='game/src/shared/'
shared=item('Folder','Shared','',item('ModuleScript','SeaShape',src(rd(S+'SeaShape.luau')))+item('Folder','Data','',item('ModuleScript','WaveSkin',src(rd(S+'Data/WaveSkin.luau')))+item('ModuleScript','WaveLight',src(rd(S+'Data/WaveLight.luau')))))
drive=item('LocalScript','Drive',src(rd('tools/studio-tests/sea_drive.client.luau')))
out='<roblox version="4">'+item('Workspace','Workspace','<bool name="StreamingEnabled">false</bool>')+item('Players','Players','<bool name="CharacterAutoLoads">false</bool>')+item('Lighting','Lighting')+item('ReplicatedStorage','ReplicatedStorage','',shared)+item('StarterPlayer','StarterPlayer','',item('StarterPlayerScripts','StarterPlayerScripts','',tree('game/src/client/Sea','Sea')+drive))+'</roblox>'
open(sys.argv[1],'w',encoding='utf8',newline='\n').write(out);print(len(out),'bytes')
