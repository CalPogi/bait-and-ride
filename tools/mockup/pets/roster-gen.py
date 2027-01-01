from pathlib import Path
from PIL import Image
P=Path('/tmp/board/project'); A=P/'art'
S=Path('/home/user/bait-and-ride/assets/art/icons')
for i in ['bubble-wisp','driftwood-sprite','foam-puff','pebble-pal','sand-swirl','coral-flame','fog-ghostlight']:
    im=Image.open(S/f'spirit-{i}.png').convert('RGBA'); im.thumbnail((300,300),Image.LANCZOS); im.save(A/f'old-{i}.webp',quality=92)

INK='#3B2314'; CREAM='#FFF6E0'
H="font-family: FredokaOne, Nunito, sans-serif; font-weight: 400"
def doc(title,w,h,body,css=''):
    return f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Nunito:wght@600;700;800&amp;display=swap">
<style>@font-face{{font-family:FredokaOne;src:url(./art/fredoka-one.woff2) format("woff2")}}body{{margin:0}}h1,h2,h3,p{{margin:0}}{css}</style>
</helmet>
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
class Component extends DCLogic {{
renderVals() {{ return {{}}; }}
}}
</script>
</body>
</html>
'''
def root(w,h,bg,color,extra,inner):
    return f'<div style="width: {w}px; height: {h}px; box-sizing: border-box; overflow: hidden; background: {bg}; color: {color}; font-family: Nunito, sans-serif; font-weight: 700; {extra}">\n{inner}\n</div>'
SEA='linear-gradient(180deg, #13648C 0%, #0D4668 100%)'
OUT=f"text-shadow: 3px 3px 0 {INK}, -2px -2px 0 {INK}, 2px -2px 0 {INK}, -2px 2px 0 {INK}"

# ---------- A
R={'Legendary':('#F2A91E',INK),'Epic':('#7B35BF','#FFFFFF'),'Rare':('#4DA3E8',INK),'Uncommon':('#5DBB4B',INK),'Common':('#C9D3DA',INK)}
GLOW={'Legendary':'#FFD978','Epic':'#DCC0F7','Rare':'#BFE0FA','Uncommon':'#CBEBC3','Common':'#E3E9ED'}
def rib(r,size=24):
    bg,fg=R[r]
    return f'<p style="margin: 0; padding: 2px 20px; border-radius: 30px; border: 3px solid {INK}; background: {bg}; color: {fg}; font-size: {size}px; line-height: {size+8}px; font-weight: 800; white-space: nowrap">{r}</p>'
def img(i,name,s):
    return f'<img src="art/pet-{i}.webp" alt="{name}" style="display: block; width: {s}px; height: {s}px; object-fit: contain">'
def card(r,extra,inner,bw=5):
    return f'<div style="box-sizing: border-box; border: {bw}px solid {INK}; border-radius: 28px; background: radial-gradient(circle at 50% 38%, {GLOW[r]} 0%, {CREAM} 68%); box-shadow: 0 8px 0 rgba(0,0,0,0.28); display: flex; align-items: center; {extra}">{inner}</div>'
def txt(name,ch,perk,ns,cs,ps,al='center'):
    return f'<h3 style="{H}; font-size: {ns}px; line-height: {int(ns*1.15)}px; white-space: nowrap">{name}</h3><p style="font-size: {cs}px; line-height: {cs+8}px; font-weight: 700">{ch} chance</p><p style="font-size: {ps}px; line-height: {ps+8}px; font-weight: 800; text-align: {al}">{perk}</p>'

fox=f'''<div style="position: relative; width: 750px; height: 540px; box-sizing: border-box; border: 8px solid #F2A91E; outline: 5px solid {INK}; border-radius: 30px; overflow: hidden; background: {CREAM}">
<div aria-hidden="true" style="position: absolute; left: -235px; top: -240px; width: 1000px; height: 1000px; background: repeating-conic-gradient(from 0deg, #FFD46B 0deg 9deg, #FFEBB2 9deg 20deg)"></div>
<div aria-hidden="true" style="position: absolute; left: 0; top: 0; width: 734px; height: 524px; background: radial-gradient(circle at 36% 50%, rgba(255,246,224,0) 30%, rgba(255,246,224,0.85) 75%)"></div>
<div style="position: absolute; left: -12px; top: 24px">{img('fox','Tide Fox',476)}</div>
<div style="position: absolute; left: 434px; top: 0; width: 290px; height: 524px; display: flex; flex-direction: column; justify-content: center; align-items: center; gap: 14px; text-align: center">
{rib('Legendary',32)}
<h3 style="{H}; font-size: 66px; line-height: 72px">Tide<br>Fox</h3>
<p style="font-size: 30px; line-height: 38px">3% chance</p>
<p style="font-size: 36px; line-height: 44px; font-weight: 800; padding: 10px 20px; border-radius: 20px; border: 4px solid {INK}; background: #FFFFFF">+20% luck</p>
</div>
</div>'''
def epic(i,n,ch,pk):
    return card('Epic','width: 520px; height: 540px; flex-direction: column; justify-content: center; gap: 2px',rib('Epic',28)+img(i,n,344).replace('display: block','display: block; margin: -6px 0')+txt(n,ch,pk,46,26,30),6)
def mid(i,n,r,ch,pk):
    return card(r,'width: 288px; height: 360px; flex-direction: column; justify-content: center; gap: 0',rib(r,22)+img(i,n,208).replace('display: block','display: block; margin: -3px 0')+txt(n,ch,pk,30,22,22))
def com(i,n,ch,pk):
    return card('Common','width: 442px; height: 214px; padding: 0 8px; gap: 4px',img(i,n,188)+f'<div style="flex: 1; display: flex; flex-direction: column; align-items: center; gap: 3px; text-align: center">{rib("Common",22)}{txt(n,ch,pk,30,22,23)}</div>')
def row(*c): return '<div style="display: flex; gap: 20px">'+''.join(c)+'</div>'
def egg(i,n,when):
    return f'<div style="height: 298px; box-sizing: border-box; border: 5px solid {INK}; border-radius: 28px; background: {CREAM}; box-shadow: 0 8px 0 rgba(0,0,0,0.28); display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 2px"><img src="art/{i}.webp" alt="{n}" style="display: block; width: 200px; height: 200px; object-fit: contain"><h3 style="{H}; font-size: 34px; line-height: 40px">{n}</h3><p style="font-size: 23px; line-height: 30px">{when}</p></div>'
main=f'''<div style="width: 1830px; display: flex; flex-direction: column; gap: 20px">
<div style="height: 122px; display: flex; flex-direction: column; justify-content: center; gap: 4px; color: #FFFFFF">
<h1 style="{H}; font-size: 72px; line-height: 80px; {OUT}">The 13 Reef Egg pets</h1>
<p style="font-size: 30px; line-height: 38px">One egg, one pet. Which one will you get?</p>
</div>
{row(fox,epic('parrot','Pirate Parrot','4%','+20% sell value'),epic('dragon','Coral Dragon','4%','+15% luck'))}
{row(mid('axolotl','Bubble Axolotl','Rare','5.5%','+10% luck'),mid('capybara','Captain Capy','Rare','5.5%','+15% tank income'),mid('redpanda','Surf Panda','Rare','5.5%','+15% ramp coins'),mid('gull','Snack Gull','Uncommon','9.5%','+10% sell value'),mid('otter','Clam Otter','Uncommon','9.5%','+10% tank income'),mid('cat','Snorkel Cat','Uncommon','9.5%','Fish tire 10% faster'))}
{row(com('duck','Puddle Duck','11%','+5% ramp coins'),com('hermit','Shelly Crab','11%','+5% sell value'),com('frog','Lily Frog','11%','10% free casts'),com('pup','Beach Pup','11%','+5% fish weight'))}
</div>'''
side=f'''<div style="width: 458px; display: flex; flex-direction: column; gap: 14px">
<h2 style="{H}; height: 60px; font-size: 48px; line-height: 60px; text-align: center; color: #FFFFFF; {OUT}">The four eggs</h2>
{egg('egg-reef','Reef Egg','At launch')}
{egg('egg-frost','Frost Egg','Update 1')}
{egg('egg-abyss','Abyss Egg','Update 2')}
{egg('egg-storm','Storm Egg','Only from the boss chase')}
</div>'''
(P/'PetRoster.dc.html').write_text(doc('The 13 Reef Egg pets',2400,1350,root(2400,1350,SEA,INK,'padding: 34px 40px; display: flex; gap: 32px',main+side)))

# ---------- B
rows=[('bubble-wisp','Bubble Wisp','+5% luck','axolotl','Bubble Axolotl','+10% luck'),
('driftwood-sprite','Driftwood Sprite','+10% ramp coins','redpanda','Surf Panda','+15% ramp coins'),
('foam-puff','Foam Puff','Tows 10% shorter','cat','Snorkel Cat','Fish tire 10% faster'),
('pebble-pal','Pebble Pal','+5% fish weight','pup','Beach Pup','+5% fish weight'),
('sand-swirl','Sand Swirl','+10% sell value','gull','Snack Gull','+10% sell value'),
('coral-flame','Coral Flame','+10% tank income','otter','Clam Otter','+10% tank income'),
('fog-ghostlight','Fog Ghostlight','10% free casts','frog','Lily Frog','10% free casts')]
def side_(src,n,p,bg,w):
    return f'<div style="width: {w}px; height: 86px; box-sizing: border-box; display: flex; align-items: center; gap: 22px; padding: 0 24px; border: 4px solid {INK}; border-radius: 22px; background: {bg}"><img src="{src}" alt="{n}" style="display: block; width: 78px; height: 78px; object-fit: contain"><h3 style="{H}; width: 250px; font-size: 30px; line-height: 36px">{n}</h3><p style="font-size: 26px; line-height: 32px; font-weight: 800; white-space: nowrap">{p}</p></div>'
ARROW=f'<svg aria-label="becomes" role="img" width="80" height="56" viewBox="0 0 80 56"><path d="M6 19H42V6L74 28L42 50V37H6Z" fill="#FF9A2E" stroke="{INK}" stroke-width="5" stroke-linejoin="round"></path></svg>'
body=f'''<h1 style="{H}; height: 66px; font-size: 52px; line-height: 66px; text-align: center; color: #FFFFFF; white-space: nowrap; {OUT}">Old spirits become pets, nobody loses anything</h1>
<div style="display: flex; gap: 24px; color: #FFFFFF; {H}; font-size: 28px; line-height: 34px; text-align: center"><p style="width: 708px">Old spirit</p><p style="width: 80px"></p><p style="width: 708px">New pet</p></div>
<div style="display: flex; flex-direction: column; gap: 7px">'''
for o,on,op,n,nn,np_ in rows:
    body+=f'<div style="display: flex; align-items: center; gap: 24px">{side_(f"art/old-{o}.webp",on,op,"#E9E2D2",708)}{ARROW}{side_(f"art/pet-{n}.webp",nn,np_,CREAM,708)}</div>\n'
body+='</div>\n<div style="display: flex; justify-content: space-between; gap: 16px; margin-top: 6px">'
for t in ["Every swap is the same perk, as strong or stronger.","A pet you had on stays on.","It happens by itself the first time you join."]:
    body+=f'<p style="height: 66px; flex-grow: 1; display: flex; align-items: center; justify-content: center; padding: 0 8px; border: 4px solid {INK}; border-radius: 20px; background: #FFD978; font-size: 23px; line-height: 30px; font-weight: 800; white-space: nowrap">{t}</p>'
body+='</div>'
(P/'SpiritSwap.dc.html').write_text(doc('Old spirits become pets',1600,900,root(1600,900,SEA,INK,'padding: 16px 40px; display: flex; flex-direction: column; gap: 8px',body)))

# ---------- C
def table(cls,head,rows,widths):
    s=f'<table class="t" style="width: 100%"><thead><tr>'
    for i,(h,w) in enumerate(zip(head,widths)):
        s+=f'<th scope="col" style="width: {w}%; text-align: {"left" if i==0 else "center"}">{h}</th>'
    s+='</tr></thead><tbody>'
    for r in rows:
        s+=f'<tr><th scope="row" style="text-align: left">{r[0]}</th>'+''.join(f'<td style="text-align: center">{c}</td>' for c in r[1:])+'</tr>'
    return s+'</tbody></table>'
css=f'.t{{border-collapse:separate;border-spacing:0;overflow:clip;border:4px solid {INK};border-radius:22px;background:{CREAM};font-size:24px;line-height:30px}}.t th,.t td{{padding:var(--p) 18px;border-bottom:2px solid #C9B28A}}.t thead th{{background:#FFD978;font-family:FredokaOne,sans-serif;font-weight:400;font-size:25px}}.t tbody th{{font-weight:700}}.t td{{font-weight:800}}.t tbody tr:last-child>*{{border-bottom:0}}.src{{--p:13px}}.pl{{--p:28px}}p{{text-wrap:pretty}}'
src=table('src',['Where free pearls come from','Pearls'],[
['Land a Rare fish (5% chance)','1'],['Land an Epic fish (5% chance)','2'],['Land a Legendary fish (5% chance)','5'],['Land a Mythic fish (5% chance)','10'],
['Each daily bounty','1'],['Bounty chest','1'],['Day 7 of your streak','10'],['First boss win of the day','2'],['Each finished Index row','5'],['Each rebirth','3'],['A pet you already have','5 to 60']],[76,24]).replace('<table class="t"','<table class="t src"')
pl=table('pl',['Player','Minutes a day','Eggs','Pets of 13'],[['Typical','17','11','7'],['Regular','35','15','9'],['Fan','65','24','10'],['Grinder','180','36','12']],[31,29,18,22]).replace('<table class="t"','<table class="t pl"')
H2=f'{H}; font-size: 36px; line-height: 44px'
body=f'''<h1 style="{H}; font-size: 54px; line-height: 66px; text-align: center">Free pearls, and how many eggs they buy</h1>
<div style="display: flex; gap: 40px">
<div style="width: 650px; display: flex; flex-direction: column; gap: 12px">
<div style="display: flex; align-items: center; gap: 12px"><img src="art/pearl.webp" alt="Pearl" style="display: block; width: 52px; height: 52px; object-fit: contain"><h2 style="{H2}">25 pearls buy 1 egg</h2></div>
{src}
<p style="font-size: 22px; line-height: 30px">10 eggs cost 225 pearls. You also get a free Reef Egg in the tutorial, and one every day 7 of your streak.</p>
</div>
<div style="width: 830px; display: flex; flex-direction: column; gap: 12px">
<h2 style="{H2}; height: 52px; line-height: 52px">After 30 days of free play</h2>
{pl}
<div style="margin-top: 12px; box-sizing: border-box; border: 4px solid {INK}; border-radius: 24px; background: #D9EEFA; padding: 20px 28px; display: flex; flex-direction: column; gap: 10px">
<h2 style="{H2}">The guarantee</h2>
<p style="font-size: 24px; line-height: 33px">After 49 eggs with no Epic, the 50th is one. Only about 1 in 300 players would ever reach it, because an Epic or better is 11% per egg.</p>
<p style="padding: 12px 18px; border-radius: 18px; border: 3px dashed {INK}; background: #FFE7A3; font-size: 24px; line-height: 33px; font-weight: 800">My idea: also guarantee the Legendary at egg 80. About 1 in 11 would reach that, so it really helps.</p>
</div>
</div>
</div>'''
(P/'PearlPlan.dc.html').write_text(doc('Free pearls and eggs',1600,1000,root(1600,1000,'#F6E7C4',INK,'padding: 30px 40px; display: flex; flex-direction: column; gap: 22px',body),css))
