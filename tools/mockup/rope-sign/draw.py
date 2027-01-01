INK='#2a0b10'
T=[(23,24),(31,22.5),(40,20.7),(49,19),(57,17.5),(64,16.1),(70,15)]
B=[(12.5,48.5),(27.5,50.5),(41.5,48),(54.5,45),(68,41.5),(79,37.5),(89,32.5)]
def stripe(i):
    (a,b),(c,d),(e,f),(g,h)=T[i],T[i+1],B[i+1],B[i]
    r=((e-g)**2+(f-h)**2)**.5/2
    return f'M{a} {b}L{c} {d}L{e} {f}A{r*.98:.2f} {r*1.15:.2f} -12 0 1 {g} {h}Z'
fills=['url(#r)','url(#w)','url(#r)','url(#w)','url(#r)','url(#s)']
awn=''.join(f'<path d="{stripe(i)}" fill="{fills[i]}"/>' for i in range(6))
sil=''.join(stripe(i) for i in range(6))
lines=''.join(f'<path d="M{T[i][0]} {T[i][1]}L{B[i][0]} {B[i][1]}" stroke="#7a1019" stroke-width=".9" opacity=".55"/>' for i in range(1,6))
body='M21 52L82 42L86 62L89 61.5Q92 61 92.4 64L94 81Q94.300 84.500 91 85.300L30 98.800Q26.500 99.500 25.500 96L19.200 78.500Q18.200 75.300 21.500 74.600L26 73.700Z'
stall=f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="4 6 96 99" width="480" height="495"><defs>
<linearGradient id="r" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ff6b60"/><stop offset=".55" stop-color="#f5383c"/><stop offset="1" stop-color="#d3121f"/></linearGradient>
<linearGradient id="w" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff"/><stop offset=".62" stop-color="#fdf6f4"/><stop offset="1" stop-color="#e2c4cc"/></linearGradient>
<linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffb3a6"/><stop offset=".6" stop-color="#f9676a"/><stop offset="1" stop-color="#e0303c"/></linearGradient>
<linearGradient id="p" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#ffd0a0"/><stop offset="1" stop-color="#d98c50"/></linearGradient>
<linearGradient id="c1" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffc070"/><stop offset="1" stop-color="#ef9a3e"/></linearGradient>
<linearGradient id="c2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e88f3a"/><stop offset="1" stop-color="#c06a2a"/></linearGradient></defs>
<g stroke="{INK}" stroke-width="9" stroke-linejoin="round" fill="{INK}"><path d="{body}"/><path d="{sil}"/></g>
<path d="M24 50L82 42L85 63L27 75Z" fill="#4d1a1d"/><path d="M30 65L79 54.500L81 63L32 74Z" fill="#7c2a28"/>
<rect x="33.500" y="61.500" width="11" height="8" rx="3.600" fill="#ffeee2" transform="rotate(-11 39 65)"/>

<path d="M22.500 52L28.500 51L33.500 75L27 76.500Z" fill="url(#p)" stroke="{INK}" stroke-width="1.400"/><path d="M75 43L81.500 42L84.500 63.200L77.500 64.700Z" fill="url(#p)" stroke="{INK}" stroke-width="1.400"/>
<path d="M21.500 75.200L89 61.500Q91 61.200 91.300 63L92 69.500L23 84L20 77.500Q19.600 75.700 21.500 75.200Z" fill="url(#c1)"/>
<path d="M23 84L92 69.500L93.200 81.500Q93.400 84 91 84.500L30 98Q27.300 98.500 26.500 96.200Z" fill="url(#c2)"/>
<path d="M23 84L92 69.500" stroke="#8a4416" stroke-width="1.500"/><path d="M81 72L82.500 86M33 82L37 96" stroke="#9a5220" stroke-width="1.100" opacity=".7"/>
<path d="M22.500 77.300L88.500 63.800" stroke="#ffe3ae" stroke-width="1.500" stroke-linecap="round" opacity=".9"/>
<path d="M26 90L88 76.500" stroke="#f5a85a" stroke-width="1" opacity=".6"/>
<path d="M22 55Q52 52 84 43.500L85 48Q54 57 24 60Z" fill="#200608" opacity=".45"/>
<path d="{sil}" fill="none" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>{awn}{lines}
<path d="M26 26L67 17.800" stroke="#fff" stroke-width="1.800" stroke-linecap="round" opacity=".75"/></svg>'''
open('stall.svg','w').write(stall)
# the rope of 7-store-v2: long pieces, a small link between them, a thin neck and a round end on the plank
def piece(y,h): # one long piece, a little thicker in its middle
    return f'M20.300 {y+1.500}Q20.300 {y} 22 {y}H30Q31.700 {y} 31.700 {y+1.500}Q32.700 {y+h/2} 31.700 {y+h-1.500}Q31.700 {y+h} 30 {y+h}H22Q20.300 {y+h} 20.300 {y+h-1.500}Q19.300 {y+h/2} 20.300 {y+1.500}Z'
def link(y): return f'M22.800 {y-1}H29.200L30.400 {y+2.500}L29.200 {y+6}H22.800L21.600 {y+2.500}Z'
NECK='M22.600 75H29.400L29.800 88.500H22.200Z'
bodies=[-5,27,54]; hs=[27,22,21.500]; links=[21.500,48.500]
shapes=[NECK]+[link(y) for y in links]+[piece(y,h) for y,h in zip(bodies,hs)]
big=''.join(f'<path d="{p}"/>' for p in shapes)
glow=''.join(f'<rect x="23" y="{y+3}" width="3.200" height="{h-7}" rx="1.600" fill="#ffe2a8" opacity=".5"/><path d="M22 {y+h-2.300}H30" stroke="#b56a2a" stroke-width="2.200" stroke-linecap="round" opacity=".7"/>' for y,h in zip(bodies,hs))
rope=f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="6 0 40 108" width="200" height="540"><defs><linearGradient id="g" gradientUnits="userSpaceOnUse" x1="20" y1="0" x2="32" y2="0"><stop offset="0" stop-color="#d28a42"/><stop offset=".35" stop-color="#ffc577"/><stop offset=".7" stop-color="#f5ad5c"/><stop offset="1" stop-color="#c67a38"/></linearGradient>
<radialGradient id="k" cx=".42" cy=".35" r=".7"><stop offset="0" stop-color="#f7b26a"/><stop offset=".6" stop-color="#dd8850"/><stop offset="1" stop-color="#b96238"/></radialGradient></defs>
<g fill="{INK}" stroke="{INK}" stroke-width="8" stroke-linejoin="round">{big}<circle cx="26" cy="94.500" r="7"/></g>
<circle cx="26" cy="94.500" r="7.200" fill="url(#k)"/><path d="{NECK}" fill="url(#g)"/>{''.join(f'<path d="{link(y)}" fill="#e39a50"/><circle cx="26" cy="{y+2.500}" r="2" fill="#ffdca6"/>' for y in links)}{''.join(f'<path d="{piece(y,h)}" fill="url(#g)" stroke="#a05c26" stroke-width=".6"/>' for y,h in zip(bodies,hs))}{glow}
<path d="M24.500 79V86" stroke="#ffe2a8" stroke-width="2" stroke-linecap="round" opacity=".8"/><path d="M21.500 92.500Q22.500 90 24.500 89.500" stroke="#ffd9a0" stroke-width="1.800" fill="none" stroke-linecap="round" opacity=".9"/></svg>'''
open('rope.svg','w').write(rope)
