import json,sys,os
B=json.load(open('/tmp/f6/blobs.json')) if len(sys.argv)>1 and sys.argv[1]=='live' else None
OUT='/home/user/f5v2/project' if B else '/tmp/f6/dev'
os.makedirs(OUT,exist_ok=True)
url=lambda n:B[n] if B else './up/'+n
FONT='<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fredoka:wght@500;600;700&amp;display=swap">'
def page(name,w,h,css,body,script='class Component extends DCLogic {\n  state = {};\n  renderVals() { return {}; }\n}'):
    pre=json.dumps({"$preview":{"width":w,"height":h}})
    open(f'{OUT}/{name}.dc.html','w').write(f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{name}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
{FONT}
<style>
body{{margin:0}}
{css}
</style>
</helmet>
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{pre}'>
{script}
</script>
</body>
</html>
''')
# ---- 12.1 the film
MARK=[["Claim",0],["Walk",4.45],["Cast",8.4],["Bite",12.35],["Reel",13.3],["Dragged",19.9],["Steer",21.75],["Catch",26.95],["Sell",30.1],["Second fish",33.7],["Tank",44.7],["Next goal",49.3]]
page('GuidePlay',1760,900,'.gf button{font:600 24px Fredoka,system-ui,sans-serif;height:56px;padding:0 20px;border:0;border-radius:28px;cursor:pointer;white-space:nowrap}.gf button:focus-visible{outline:4px solid #fff;outline-offset:3px}',f'''<div class="gf" style="position:relative;width:1760px;height:900px;background:#0b4f74;overflow:hidden;font-family:Fredoka,system-ui,sans-serif">
<video ref="{{{{ vid }}}}" onClick="{{{{ toggle }}}}" onTimeUpdate="{{{{ tick }}}}" onPlay="{{{{ sync }}}}" onPause="{{{{ sync }}}}" src="{url('film.mp4')}" poster="{url('s02.webp')}" muted loop playsinline preload="metadata" aria-label="A new player's first five minutes, as a film" style="display:block;width:1760px;height:792px;background:#0b4f74;cursor:pointer"></video>
<div style="position:absolute;left:24px;right:24px;top:818px;display:flex;gap:8px;align-items:center">
<button onClick="{{{{ toggle }}}}" style="background:#ff8a1f;color:#2b1406;width:116px">{{{{ label }}}}</button>
<sc-for list="{{{{ marks }}}}" as="m" hint-placeholder-count="12"><button onClick="{{{{ m.go }}}}" aria-pressed="{{{{ m.on }}}}" style="background:{{{{ m.bg }}}};color:{{{{ m.fg }}}}">{{{{ m.name }}}}</button></sc-for>
</div>
</div>''','''const MARKS = '''+json.dumps(MARK)+''';
class Component extends DCLogic {
  state = { at: 0, playing: false };
  video = null;
  vid = (el) => { this.video = el; if (el) el.muted = true; };
  sync = () => this.setState({ playing: !!this.video && !this.video.paused });
  toggle = () => { const v = this.video; if (!v) return; if (v.paused) v.play().catch(() => {}); else v.pause(); };
  tick = () => { const t = this.video ? this.video.currentTime : 0; let i = 0; MARKS.forEach((m, n) => { if (t >= m[1] - .05) i = n; }); if (i !== this.state.at) this.setState({ at: i }); };
  renderVals() {
    return { vid: this.vid, toggle: this.toggle, tick: this.tick, sync: this.sync, label: this.state.playing ? 'Pause' : 'Play',
      marks: MARKS.map((m, i) => ({ name: m[0], on: i === this.state.at, bg: i === this.state.at ? '#ffd23a' : '#ffffff', fg: i === this.state.at ? '#422a1a' : '#0b4f74', go: () => { const v = this.video; if (!v) return; v.currentTime = m[1]; v.play().catch(() => {}); this.setState({ at: i }); } })) };
  }
}''')
# ---- 12.2 the steps
S=[('0:00','Claim your island','One button, one time.'),('0:15','Walk to the light','It stands where you fish.'),('0:30','Cast','Hold, let go in the gold.'),('0:45','Bite','It waits for your tap.'),
('0:50','Reel','Hold while it rests, let go while it fights.'),('1:05','One mistake','The line turns red. The first fish never gets away.'),('1:15','Get dragged off','Straight onto your board.'),('1:25','Steer','Press left or right.'),
('1:45','First catch','Always a Clownfish.'),('1:55','First sale','Sell glows. 40K coins.'),('3:15','A better fish','You catch it alone. Always an Uncommon.'),('3:30','Your tank','It pays 11 coins every second.')]
cells=''.join(f'''<div><img src="{url('s%02d.webp'%(i+1))}" alt="{t[1]}" style="display:block;width:840px;height:378px;border-radius:18px">
<div style="display:flex;align-items:baseline;gap:16px;margin-top:16px"><span style="font-weight:700;font-size:40px;line-height:46px;color:#ffd23a">{t[0]}</span><span style="font-weight:700;font-size:40px;line-height:46px;color:#fff">{t[1]}</span></div>
<div style="font-weight:500;font-size:28px;line-height:36px;color:#cfeaf6;margin-top:2px">{t[2]}</div></div>''' for i,t in enumerate(S))
page('GuideSteps',3520,1620,'',f'''<div style="width:3520px;height:1620px;box-sizing:border-box;padding:40px 38px;background:#0b4f74;font-family:Fredoka,system-ui,sans-serif;display:grid;grid-template-columns:repeat(4, minmax(0, 1fr));column-gap:28px;row-gap:44px;align-content:start">{cells}</div>''')
# ---- 12.3 where players quit. Example numbers.
E=[('Joined',100,'s01'),('Loaded in',96,'s01'),('Claimed',91,'s01'),('At the light',88,'s02'),('First cast',84,'s03'),('First bite',81,'s04'),('Reeled in',58,'s05'),('First catch',54,'s09'),('First sale',52,'s10'),('Second catch',45,'s11'),('Fish in tank',43,'s12'),('Bought a rod',31,'s13')]
bars='';H=430;W=126
for i,(n,v,im) in enumerate(E):
    bad=n=='Reeled in';h=int(H*v/100);x=44+i*140
    bars+=f'''<div style="position:absolute;left:{x}px;top:{250+H-h}px;width:{W}px;height:{h}px;border-radius:14px;overflow:hidden;background:{'#ff7a5c' if bad else '#2fb5dc'}"><div style="padding-top:10px;text-align:center;font-weight:700;font-size:36px;line-height:40px;color:#06283c">{v}</div></div>
<div style="position:absolute;left:{x}px;top:{250+H+14}px;width:{W}px;text-align:center;font-weight:600;font-size:23px;line-height:27px;color:{'#ffb3a1' if bad else '#fff'}">{n}</div>'''
page('GuideEvents',1760,1040,'',f'''<div style="position:relative;width:1760px;height:1040px;background:#0b4f74;font-family:Fredoka,system-ui,sans-serif;color:#fff;overflow:hidden">
<div style="position:absolute;left:44px;top:36px;font-weight:700;font-size:58px;line-height:66px">Where do new players quit?</div>
<div style="position:absolute;left:44px;top:106px;width:1300px;font-weight:500;font-size:28px;line-height:36px;color:#cfeaf6">Out of 100 new players, how many reach each step. These numbers are made up to show the idea.</div>
{bars}
<div style="position:absolute;left:{44+6*140-8}px;top:176px;width:720px;font-weight:600;font-size:32px;line-height:40px;color:#ffb3a1">The biggest drop. <br>Here, reeling is too hard, so that gets fixed first.</div>
<div style="position:absolute;left:44px;right:44px;top:792px;display:grid;grid-template-columns:repeat(4, minmax(0, 1fr));gap:24px;font-weight:500;font-size:26px;line-height:33px;color:#cfeaf6">
<div><b style="display:block;font-weight:700;font-size:31px;line-height:40px;color:#ffd23a">Skipped the guide</b>and at which step</div>
<div><b style="display:block;font-weight:700;font-size:31px;line-height:40px;color:#ffd23a">Left early</b>the last step and minutes played</div>
<div><b style="display:block;font-weight:700;font-size:31px;line-height:40px;color:#ffd23a">Lost a fish</b>line snapped, hearts gone or missed the bite</div>
<div><b style="display:block;font-weight:700;font-size:31px;line-height:40px;color:#ffd23a">Time to first catch</b>should get shorter with each fix</div></div>
<div style="position:absolute;left:44px;top:960px;font-weight:500;font-size:25px;line-height:32px;color:#cfeaf6">Roblox draws this chart for free on the Creator Hub, once the game is published. It counts steps, never names or chat.</div>
</div>''')
