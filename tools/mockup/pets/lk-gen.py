# writes the three artboards
import pathlib
P=pathlib.Path('/tmp/board/project')
FONT="""@font-face{font-family:'Fredoka One';src:url(./art/lk-fredoka-one.woff2)}
body{margin:0}
.lk{position:relative;width:1600px;overflow:hidden;font-family:'Fredoka One','Trebuchet MS',sans-serif;color:#3b2314;line-height:1.2}
.lk *{box-sizing:border-box;margin:0;padding:0;font-weight:400}
.lk button{font:inherit;color:inherit;background-color:transparent;border:0;cursor:pointer}
.lk button:active{transform:scale(.95)}
.lk button:focus-visible,.lk input:focus-visible{outline:4px solid #1667c9;outline-offset:3px}
.w{color:#fff;-webkit-text-stroke:.18em #3b2314;paint-order:stroke fill;white-space:nowrap}"""

def page(name,title,w,h,css,body,script):
    (P/name).write_text(f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<style>
{FONT}
{css}
</style>
</helmet>
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
{script}
</script>
</body>
</html>
""")

def bgimg(key,extra=''):
    return f'<img src="{{{{art.{key}}}}}" alt="" style="position:absolute;left:0;top:0;width:100%;height:100%;{extra}">'

def header(title):
    return f"""{bgimg('bg')}
<div style="position:absolute;left:36px;top:-12px;width:390px;height:130px">
<img src="{{{{art.sign}}}}" alt="" style="position:absolute;left:0;top:0;width:390px;height:130px">
<h1 class="w" style="position:absolute;left:0;right:0;top:48px;text-align:center;font-size:56px;line-height:64px">{title}</h1>
</div>
<button type="button" aria-label="Close" style="position:absolute;right:30px;top:18px;width:96px;height:94px"><img src="{{{{art.close}}}}" alt="" style="width:96px;height:94px"></button>"""

def panel(x,y,w,h):
    return f'position:absolute;left:{x}px;top:{y}px;width:{w}px;height:{h}px;background:#fdeccb;border:5px solid #3b2314;border-radius:30px;box-shadow:inset 0 0 0 8px #d99a58,inset 0 0 0 11px #3b2314,0 14px 30px rgba(0,0,0,.35)'

# ---------------- A: Luck
def row(key,icon,name,sub,control):
    return f"""<div style="display:flex;align-items:center;gap:16px;height:62px;padding:0 16px;background:#fffaf0;border:3px solid #3b2314;border-radius:18px">
{TWO if icon=='TWO' else '<img src="{{art.pet}}" alt="" style="width:68px;height:68px;margin:-6px -10px;flex:none">' if icon=='pet' else '<img src="{{art.'+icon+'}}" alt="" style="width:48px;height:48px;object-fit:contain;flex:none">'}
<div style="flex:1;min-width:0"><p style="font-size:26px;white-space:nowrap">{name}</p><p style="font-size:20px;color:#76503a;white-space:nowrap">{sub}</p></div>
{control}
<p style="width:96px;text-align:right;font-size:30px;white-space:nowrap;color:{{{{{key}.color}}}}">{{{{{key}.value}}}}</p>
</div>"""

TWO='''<svg aria-hidden="true" viewBox="0 0 52 52" style="width:52px;height:52px;flex:none"><g stroke="#3b2314" stroke-width="3" stroke-linejoin="round"><rect x="27" y="27" width="22" height="20" rx="6" fill="#a25ce0"/><rect x="29" y="9" width="18" height="18" rx="7" fill="#c98a5e"/><rect x="4" y="29" width="26" height="20" rx="6" fill="#4da3e8"/><rect x="7" y="8" width="20" height="21" rx="8" fill="#ffd3a8"/></g></svg>'''
def toggle(key,label):
    return f"""<button type="button" aria-label="{label}" aria-pressed="{{{{{key}.on}}}}" onClick="{{{{{key}.flip}}}}" style="width:112px;height:48px;border-radius:24px;border:3px solid #3b2314;background:{{{{{key}.bg}}}};flex:none"><span class="w" style="font-size:24px">{{{{{key}.word}}}}</span></button>"""

def step(label,handler,sign):
    return f"""<button type="button" aria-label="{label}" onClick="{{{{{handler}}}}}" style="width:52px;height:48px;border-radius:16px;border:3px solid #3b2314;background:#22b5b0;flex:none"><span class="w" style="display:block;font-size:34px;line-height:40px">{sign}</span></button>"""

rows_a = [
 row('rod','rod','Rod','Better rods, more luck',toggle('rod','Rod luck')),
 row('bait','bait','Bait','Used on each cast',toggle('bait','Bait luck')),
 row('pet','pet','Pet','Tide Fox is with you',toggle('pet','Pet luck')),
 row('friends','TWO','Friends here','+10% each, up to +30%',
     '<div style="display:flex;align-items:center;gap:10px">'+step('One friend less','friendsDown','-')+'<p aria-live="polite" style="width:40px;text-align:center;font-size:30px">{{friendCount}}</p>'+step('One friend more','friendsUp','+')+'</div>'),
]
dry = """<div style="padding:4px 16px 2px;background:#fffaf0;border:3px solid #3b2314;border-radius:18px">
<div style="display:flex;align-items:center;gap:16px">
<img src="{{art.fish}}" alt="" style="width:48px;height:48px;object-fit:contain;flex:none">
<div style="flex:1;min-width:0"><p style="font-size:26px;white-space:nowrap">Dry streak</p><p style="font-size:20px;color:#76503a;white-space:nowrap">+2% per catch with no Epic or better</p></div>
<p style="width:96px;text-align:right;font-size:30px;white-space:nowrap;color:{{dry.color}}">{{dry.value}}</p>
</div>
<div style="display:flex;align-items:center;gap:16px;margin-top:2px">
<input type="range" min="0" max="25" step="1" value="{{streak}}" onChange="{{setStreak}}" aria-label="Catches with no Epic or better" style="flex:1;height:44px;accent-color:#e8761c;cursor:pointer">
<p style="width:150px;font-size:22px;white-space:nowrap">{{streakWord}}</p>
<button type="button" onClick="{{landEpic}}" style="width:190px;height:46px;border-radius:16px;border:3px solid #3b2314;background:#a25ce0;flex:none"><span class="w" style="font-size:22px">Land an Epic</span></button>
</div>
</div>"""
rows_b=[
 row('weekend','clover','Lucky Weekend','Everyone, Saturday and Sunday',toggle('weekend','Lucky Weekend')),
 row('boost','boost','2x Luck boost','Lasts a short time',toggle('boost','2x Luck boost')),
 row('charm','charm','Lucky Charm pass','Always on once you own it',toggle('charm','Lucky Charm pass')),
]
RAR=[('common','Common','#C9D3DA'),('uncommon','Uncommon','#5DBB4B'),('rare','Rare','#4DA3E8'),('epic','Epic','#A25CE0'),('legendary','Legendary','#F2A91E'),('mythic','Mythic','#ff5c9a')]
trs=''.join(f"""<tr><th scope="row"><div style="display:flex;align-items:center;gap:12px"><span style="display:block;width:24px;height:24px;border-radius:7px;border:3px solid #3b2314;background:{c};flex:none"></span><span>{n}</span></div></th><td><div style="font-size:30px">{{{{{k}.pct}}}}</div></td><td><div style="color:#76503a">{{{{{k}.one}}}}</div></td></tr>
""" for k,n,c in RAR)

body_a=f"""<div class="lk" style="height:900px">
{header('Luck')}
<div style="{panel(40,124,830,764)}">
<div style="display:flex;align-items:center;gap:20px;height:108px;padding:8px 34px 0">
<img src="{{{{art.clover}}}}" alt="" style="width:104px;height:104px">
<p style="font-size:44px;white-space:nowrap">Your luck</p>
<p aria-live="polite" class="w" style="margin-left:auto;font-size:96px;line-height:104px;-webkit-text-stroke:.14em #3b2314;color:#8cf05a">+{{{{total}}}}%</p>
</div>
<div style="display:flex;flex-direction:column;gap:6px;padding:4px 28px 0">
{''.join(rows_a)}{dry}{''.join(rows_b)}
</div>
</div>
<div style="{panel(900,124,660,764)}">
<div style="padding:24px 34px 0">
<h2 style="font-size:36px">Your odds right now</h2>
<p style="font-size:24px;color:#76503a">in this water: Mythic water</p>
<table class="odds" style="width:592px;margin-top:12px">
<thead><tr><th scope="col" style="width:44%">Fish</th><th scope="col" style="width:31%">Chance</th><th scope="col" style="width:25%">1 in</th></tr></thead>
<tbody>
{trs}</tbody>
</table>
<div style="margin-top:16px;padding:10px 20px;border-radius:18px;border:3px solid #3b2314;background:#ffd23a">
<p style="font-size:28px">Luck that counts: +{{{{felt}}}}%</p>
</div>
<p style="margin-top:12px;font-size:22px;line-height:30px">Over +100% counts half.<br>It never counts for more than +160%.</p>
<p style="margin-top:12px;padding-top:12px;border-top:3px solid #d99a58;font-size:22px;line-height:31px">Weather can raise single fish.<br>That never adds to your luck.</p>
</div>
</div>
</div>"""
css_a=""".odds{border-collapse:separate;border-spacing:0;overflow:clip;border:3px solid #3b2314;border-radius:18px;background:#fffaf0;table-layout:fixed;font-size:24px}
.lk .odds th,.lk .odds td{height:50px;padding:0 18px;text-align:left;border-bottom:2px solid #ead3a4}
.lk .odds thead th{height:40px;font-size:20px;color:#76503a}
.odds tbody tr:last-child th,.odds tbody tr:last-child td{border-bottom:0}"""
script_a="""const ART = {
  bg: './art/lk-bg.webp', sign: './art/lk-title-sign.webp', close: './art/lk-close-button.webp',
  clover: './art/lk-rw-clover.webp', rod: './art/lk-fishing-rod.webp', bait: './art/lk-bait-shrimp.webp',
  pet: './art/pet-fox.webp', fish: './art/lk-bw-ico-fish.webp', boost: './art/lk-boost-luck.webp', charm: './art/lk-pass-lucky-charm.webp'
};
const ODDS = [['common', 27], ['uncommon', 37], ['rare', 26], ['epic', 8], ['legendary', 1.5], ['mythic', 0.15]];
class Component extends DCLogic {
  state = { rod: true, bait: true, pet: true, friends: 2, streak: 0, weekend: false, boost: false, charm: false };
  renderVals() {
    const s = this.state;
    const paint = (n) => ({ value: '+' + n + '%', color: n ? '#24791f' : '#8a6a55' });
    const sw = (key, amount) => {
      const on = s[key];
      return { ...paint(on ? amount : 0), on: on ? 'true' : 'false', word: on ? 'On' : 'Off', bg: on ? '#46b83a' : '#a8978a',
        flip: () => this.setState((p) => ({ [key]: !p[key] })) };
    };
    const friendLuck = Math.min(s.friends, 3) * 10;
    const dryLuck = Math.min(s.streak * 2, 50);
    const total = (s.rod ? 15 : 0) + (s.bait ? 10 : 0) + (s.pet ? 20 : 0) + friendLuck + dryLuck + (s.weekend ? 100 : 0) + (s.boost ? 100 : 0) + (s.charm ? 25 : 0);
    const l = total / 100;
    const f = Math.min(Math.min(l, 1) + Math.max(0, l - 1) * 0.5, 1.6);
    const weights = ODDS.map(([k, w]) => [k, k === 'rare' ? w * (1 + 0.5 * f) : (k === 'common' || k === 'uncommon') ? w : w * (1 + f)]);
    const sum = weights.reduce((a, [, w]) => a + w, 0);
    const rows = {};
    for (const [k, w] of weights) {
      const p = w / sum;
      const n = 1 / p;
      rows[k] = { pct: (p * 100).toFixed(k === 'mythic' || k === 'legendary' ? 3 : 2) + '%', one: '1 in ' + (n < 100 ? n.toFixed(1) : Math.round(n).toLocaleString('en-US')) };
    }
    return {
      art: ART, ...rows,
      rod: sw('rod', 15), bait: sw('bait', 10), pet: sw('pet', 20), weekend: sw('weekend', 100), boost: sw('boost', 100), charm: sw('charm', 25),
      friends: paint(friendLuck), friendCount: s.friends,
      friendsDown: () => this.setState((p) => ({ friends: Math.max(0, p.friends - 1) })),
      friendsUp: () => this.setState((p) => ({ friends: Math.min(3, p.friends + 1) })),
      dry: paint(dryLuck), streak: s.streak, streakWord: s.streak + (s.streak === 1 ? ' catch' : s.streak === 25 ? '+ catches' : ' catches'),
      setStreak: (e) => this.setState({ streak: Number(e.target.value) }),
      landEpic: () => this.setState({ streak: 0 }),
      total, felt: Math.round(f * 1000) / 10
    };
  }
}"""
page('LuckPage.dc.html','Luck screen',1600,900,css_a,body_a,script_a)

# ---------------- B: Friends
def avatar(shirt,hair,skin):
    # original blocky player figure
    return f"""<svg aria-hidden="true" viewBox="0 0 100 130" style="position:absolute;left:4px;top:8px;width:116px;height:151px">
<g stroke="#3b2314" stroke-width="5" stroke-linejoin="round">
<rect x="28" y="92" width="21" height="32" rx="5" fill="#3f6fb5"/><rect x="51" y="92" width="21" height="32" rx="5" fill="#3f6fb5"/>
<rect x="8" y="58" width="17" height="38" rx="7" fill="{skin}"/><rect x="75" y="58" width="17" height="38" rx="7" fill="{skin}"/>
<rect x="22" y="56" width="56" height="42" rx="8" fill="{shirt}"/>
<rect x="22" y="10" width="56" height="48" rx="16" fill="{skin}"/>
<path d="M19 30 Q18 6 50 5 Q82 6 81 30 Q64 20 50 24 Q36 20 19 30 Z" fill="{hair}"/>
</g>
<g fill="#3b2314"><ellipse cx="39" cy="38" rx="4" ry="5.5"/><ellipse cx="61" cy="38" rx="4" ry="5.5"/></g>
<path d="M41 47 Q50 55 59 47" fill="none" stroke="#3b2314" stroke-width="4" stroke-linecap="round"/>
</svg>"""
def seat(name,av,pet,tag,tagbg):
    return f"""<div style="display:flex;flex-direction:column;align-items:center;height:300px;padding-top:6px;background:#fffaf0;border:4px solid #3b2314;border-radius:22px">
<div style="position:relative;width:166px;height:200px">{av}<img src="{{{{art.{pet}}}}}" alt="" style="position:absolute;right:-6px;bottom:-8px;width:126px;height:126px"></div>
<p style="font-size:24px;margin-top:4px;white-space:nowrap">{name}</p>
{'<p class="w" style="margin-top:8px;padding:0 14px;height:38px;line-height:32px;border-radius:19px;border:3px solid #3b2314;background:'+tagbg+';font-size:22px">'+tag+'</p>' if tag else ''}
</div>"""
empty="""<div style="display:flex;flex-direction:column;align-items:center;height:300px;padding-top:6px;border:5px dashed #9a6a42;border-radius:22px;background:#f7dfb2">
<div style="width:166px;height:200px;display:flex;align-items:center;justify-content:center"><p aria-hidden="true" style="font-size:110px;color:#9a6a42">+</p></div>
<p style="font-size:24px;margin-top:6px;white-space:nowrap">Open seat</p>
<p style="margin-top:6px;height:36px;line-height:36px;font-size:22px;color:#76503a">+10% more</p>
</div>"""
def node(done,i):
    if done:
        return '<div style="width:74px;height:74px;border-radius:37px;border:4px solid #3b2314;background:#8fe06a;display:flex;align-items:center;justify-content:center"><img src="{{art.check}}" alt="Done" style="width:46px"></div>'
    return f'<div style="width:74px;height:74px;border-radius:37px;border:4px solid #3b2314;background:#fffaf0;display:flex;align-items:center;justify-content:center"><p style="font-size:32px;color:#9a6a42">{i}</p></div>'
def prize(img,text):
    return f"""<div style="flex:1;display:flex;flex-direction:column;align-items:center;gap:6px;height:194px;padding-top:12px;background:#fffaf0;border:4px solid #3b2314;border-radius:22px">
<img src="{{{{art.{img}}}}}" alt="" style="width:120px;height:124px;object-fit:contain">
<p style="font-size:28px;white-space:nowrap">{text}</p>
</div>"""
body_b=f"""<div class="lk" style="height:900px">
{header('Friends')}
<div style="{panel(40,128,810,742)}">
<div style="padding:30px 32px 0">
<h2 style="font-size:46px">Crew luck</h2>
<p style="font-size:24px;line-height:32px;margin-top:4px">Fish with Roblox friends on your server.<br>Each one gives the whole crew +10% luck, up to +30%.</p>
<div style="display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;margin-top:30px">
{seat('You',avatar('#ff8a2b','#5a3418','#ffd3a8'),'duck','','')}
{seat('ReefRae',avatar('#a25ce0','#222a44','#c98a5e'),'otter','+10%','#46b83a')}
{seat('TunaTom',avatar('#4da3e8','#e0a12e','#f6c39a'),'cat','+10%','#46b83a')}
{empty}
</div>
<div style="display:flex;align-items:center;justify-content:center;gap:24px;margin-top:34px;height:178px;border-radius:26px;border:4px solid #3b2314;background:#1f8f9c">
<img src="{{{{art.clover}}}}" alt="" style="width:112px;height:112px">
<p class="w" style="font-size:88px;line-height:100px;color:#b9ff7a">+20%</p>
<p class="w" style="font-size:46px">luck now</p>
</div>
</div>
</div>
<div style="{panel(880,128,680,742)}">
<div style="padding:30px 34px 0">
<h2 style="font-size:46px">Bring a new friend</h2>
<p style="font-size:24px;margin-top:4px">You both get:</p>
<div style="display:flex;gap:16px;margin-top:12px">
{prize('egg','1 Reef Egg')}
{prize('boost','2x Luck, 30 min')}
</div>
<p style="margin-top:14px;font-size:24px;line-height:32px">You get it once your friend has landed 10 fish.<br>Only friends new to the game count.</p>
<div style="display:flex;align-items:baseline;justify-content:space-between;margin-top:20px">
<p style="font-size:30px">2 of 5 friends done</p>
</div>
<div role="group" aria-label="2 of 5 friends done" style="position:relative;display:flex;justify-content:space-between;margin-top:10px">
<div style="position:absolute;left:30px;right:30px;top:31px;height:12px;background:#d99a58;border:3px solid #3b2314;border-radius:6px"></div>
<div style="position:relative">{node(True,1)}</div><div style="position:relative">{node(True,2)}</div><div style="position:relative">{node(False,3)}</div><div style="position:relative">{node(False,4)}</div><div style="position:relative">{node(False,5)}</div>
</div>
<button type="button" onClick="{{{{invite}}}}" style="position:relative;display:block;width:440px;height:104px;margin:22px auto 0"><img src="{{{{art.orange}}}}" alt="" style="position:absolute;left:0;top:0;width:100%;height:100%"><span class="w" style="position:relative;font-size:48px">Invite</span></button>
<p aria-live="polite" style="margin-top:10px;text-align:center;font-size:20px;color:#76503a">{{{{note}}}}</p>
</div>
</div>
</div>"""
script_b="""const ART = {
  bg: './art/lk-bg.webp', sign: './art/lk-title-sign.webp', close: './art/lk-close-button.webp',
  clover: './art/lk-rw-clover.webp', check: './art/lk-rw-check.webp', boost: './art/lk-boost-luck.webp', orange: './art/lk-rv-btn-orange.webp',
  duck: './art/pet-duck.webp', otter: './art/pet-otter.webp', cat: './art/pet-cat.webp', egg: './art/egg-reef.webp'
};
class Component extends DCLogic {
  state = { asked: false };
  renderVals() {
    return {
      art: ART,
      note: this.state.asked ? "Roblox's invite window opens here." : 'No prize just for sending an invite.',
      invite: () => this.setState({ asked: true })
    };
  }
}"""
page('InvitePage.dc.html','Friends screen',1600,900,'',body_b,script_b)

# ---------------- C: options
def pill(t,bg,fg='#fff'):
    return f'<div style="display:inline-block;padding:8px 16px;border-radius:22px;border:3px solid #3b2314;background:{bg};color:{fg};font-family:\'Fredoka One\',sans-serif;font-size:22px;line-height:28px">{t}</div>'
PICK=pill('Pick: at launch','#24791f'); LATER=pill('Later, with the boss chase','#1667c9'); OUT=pill('Leave out for now','#6b5a50')
ideas=[
 ('1','Crew luck','+10% luck for each Roblox friend on your server, up to +30%. Everyone in the crew gets it.','Playing together is better for all of you, so you ask a friend to join.','Players with no friends online get nothing. Friends who always play together have it all the time.',PICK),
 ('2','New friend reward','You and your new friend each get 1 Reef Egg and 30 minutes of 2x Luck after they land 10 fish. Up to 5 friends.','It pays for bringing someone who really plays, not for sending invites.','Someone may make spare accounts. The 10 fish and the 5 friend limit keep that small. The game must remember who is new.',PICK),
 ('3','Dry streak luck','+2% for each catch with no Epic or better, up to +50%. It goes back to 0 when you land one.','A bad run slowly gets better, so it feels fair.','It makes good fish a bit more common for everyone. The odds table must change with it.',PICK),
 ('4','Lucky Weekend','+100% luck for everyone, Saturday and Sunday, one weekend a month. It has its own board, 12.7.','A free treat for all, and a date to come back for.','Other weekends can feel plain. A bought 2x Luck adds less then, because of the half rule and the ceiling.',PICK),
 ('5','Lucky Tide','+25% for the whole server for 10 minutes after anyone lands a Mythic or the server beats the boss.','One great catch makes everybody cheer.','Busy servers could have it on very often. It needs the boss chase to feel like an event.',LATER),
 ('6','Index luck','+2% for good for each rarity row you finish, up to +12%.','A reason to finish the Index.','Permanent luck only ever piles up, and it is hard to take back.',OUT),
]
idea_rows=''.join(f"""<tr><th scope="row"><div class="name">{n}. {t}</div></th><td><div>{a}</div></td><td><div>{b}</div></td><td><div>{c}</div></td><td><div>{v}</div></td></tr>
""" for n,t,a,b,c,v in ideas)
odds=[('0%','12.5','66','664'),('+30% (three friends)','10.2','55','546'),('+50% (long dry streak)','9.2','49','493'),('Everything stacked today','6.5','35','348'),('Everything stacked with the new luck and the +160% ceiling','6.5','35','348'),("Lucky Weekend on a normal day's gear (+45% own luck, +145% in all, counts as +122%)",'7.2','38','382')]
odds_rows=''.join(f'<tr><th scope="row"><div>{a}</div></th><td><div>{b}</div></td><td><div>{c}</div></td><td><div>{d}</div></td></tr>\n' for a,b,c,d in odds)
body_c=f"""<div class="lk" style="height:1820px;box-sizing:border-box;background:#fdf3de;padding:52px 60px">
<h1 style="font-size:52px">Luck ideas, and what I'd pick</h1>
<table class="t" style="width:1480px;margin-top:28px">
<thead><tr><th scope="col" style="width:16%">Idea</th><th scope="col" style="width:24%">What it does</th><th scope="col" style="width:18%">Why</th><th scope="col" style="width:25%">The catch</th><th scope="col" style="width:17%">Verdict</th></tr></thead>
<tbody>
{idea_rows}</tbody>
</table>
<h2 style="font-size:34px;margin-top:44px">One in how many bites, in the Mythic water</h2>
<table class="t" style="width:1480px;margin-top:18px">
<thead><tr><th scope="col" style="width:49%">Luck</th><th scope="col" style="width:17%">Epic</th><th scope="col" style="width:17%">Legendary</th><th scope="col" style="width:17%">Mythic</th></tr></thead>
<tbody>
{odds_rows}</tbody>
</table>
<p style="margin-top:28px;font-size:30px">With the ceiling, the best possible odds stay as they are today.</p>
</div>"""
css_c=""".t{border-collapse:separate;border-spacing:0;overflow:clip;table-layout:fixed;border:3px solid #3b2314;border-radius:18px;background:#fffdf7;font-family:system-ui,-apple-system,'Segoe UI',sans-serif;font-size:22px;line-height:30px}
.lk .t th,.lk .t td{padding:16px 18px;text-align:left;vertical-align:top;border-bottom:2px solid #e6cf9f}
.lk .t thead th{background:#f3dcab;font-family:'Fredoka One',sans-serif;font-size:22px;padding-top:12px;padding-bottom:12px}
.lk .t .name{font-family:'Fredoka One',sans-serif;font-size:26px}
.t tbody tr:last-child th,.t tbody tr:last-child td{border-bottom:0}"""
page('LuckOptions.dc.html','Luck ideas compared',1600,1820,css_c,body_c,"class Component extends DCLogic {\n  renderVals() { return {}; }\n}")
