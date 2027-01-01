INK='#2a0b10'
T=[(21,22.5),(29,20.6),(38,18.8),(46,17.2),(54,15.6),(61,14),(67,12.6)]
B=[(10.5,48),(25,48.5),(39,46.5),(51.5,44),(65,41),(77,37.5),(87.5,34)]
def stripe(i):
    (a,b),(c,d),(e,f),(g,h)=T[i],T[i+1],B[i+1],B[i]
    r=((e-g)**2+(f-h)**2)**.5/2
    return f'M{a} {b}L{c} {d}L{e} {f}A{r*.98:.2f} {r*1.15:.2f} -12 0 1 {g} {h}Z'
fills=['url(#r)','url(#w)']*3
awn=''.join(f'<path d="{stripe(i)}" fill="{fills[i]}"/>' for i in range(6))
sil=''.join(stripe(i) for i in range(6))
lines=''.join(f'<path d="M{T[i][0]} {T[i][1]}L{B[i][0]} {B[i][1]}" stroke="#7a1019" stroke-width=".9" opacity=".55"/>' for i in range(1,6))
body='M21 52L82 42L86 62L89 61.5Q92 61 92.4 64L94 81Q94.300 84.500 91 85.300L30 98.800Q26.500 99.500 25.500 96L19.200 78.500Q18.200 75.300 21.500 74.600L26 73.700Z'
stall=f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="4 6 96 99" width="480" height="495"><defs>
<linearGradient id="r" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ff6b60"/><stop offset=".55" stop-color="#f5383c"/><stop offset="1" stop-color="#d3121f"/></linearGradient>
<linearGradient id="w" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff"/><stop offset=".62" stop-color="#fdf6f4"/><stop offset="1" stop-color="#e2c4cc"/></linearGradient>
<linearGradient id="p" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#ffd0a0"/><stop offset="1" stop-color="#d98c50"/></linearGradient>
<linearGradient id="c1" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffc070"/><stop offset="1" stop-color="#ef9a3e"/></linearGradient>
<linearGradient id="c2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e88f3a"/><stop offset="1" stop-color="#c06a2a"/></linearGradient></defs>
<g stroke="{INK}" stroke-width="9" stroke-linejoin="round" fill="{INK}"><path d="{body}"/><path d="{sil}"/></g>
<path d="M24 50L82 42L85 63L27 75Z" fill="#4d1a1d"/><path d="M30 65L79 54.500L81 63L32 74Z" fill="#7c2a28"/>
<rect x="33.500" y="61.500" width="11" height="8" rx="3.600" fill="#ffeee2" transform="rotate(-11 39 65)"/>

<path d="M22.500 52L28.500 51L33.500 75L27 76.500Z" fill="url(#p)" stroke="{INK}" stroke-width="1.400"/><path d="M72 43L78.500 42L83.500 63.500L76.500 65Z" fill="url(#p)" stroke="{INK}" stroke-width="1.400"/>
<path d="M21.500 75.200L89 61.500Q91 61.200 91.300 63L92 69.500L23 84L20 77.500Q19.600 75.700 21.500 75.200Z" fill="url(#c1)"/>
<path d="M23 84L92 69.500L93.200 81.500Q93.400 84 91 84.500L30 98Q27.300 98.500 26.500 96.200Z" fill="url(#c2)"/>
<path d="M23 84L92 69.500" stroke="#8a4416" stroke-width="1.500"/><path d="M81 72L82.500 86M33 82L37 96" stroke="#9a5220" stroke-width="1.100" opacity=".7"/>
<path d="M22.500 77.300L88.500 63.800" stroke="#ffe3ae" stroke-width="1.500" stroke-linecap="round" opacity=".9"/>
<path d="M26 90L88 76.500" stroke="#f5a85a" stroke-width="1" opacity=".6"/>
<path d="M22 55Q52 52 84 43.500L85 48Q54 57 24 60Z" fill="#200608" opacity=".45"/>
<path d="{sil}" fill="none" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>{awn}{lines}
<path d="M24 25L64.500 16" stroke="#fff" stroke-width="1.800" stroke-linecap="round" opacity=".75"/></svg>'''
open('stall.svg','w').write(stall)
# the rope: one turn of the twist is 11 px high, so the picture repeats
def rope(h,knot):
    L=14
    n=int(h//11)+3
    tw=''.join(f'<path d="M{19.5} {y*11+9}C{22} {y*11+8} {29} {y*11+2} {32.5} {y*11-2}" stroke="#a35d1c" stroke-width="2" fill="none" stroke-linecap="round"/><path d="M{21} {y*11+5.5}C{23} {y*11+4.5} {27} {y*11+1} {29} {y*11-1.5}" stroke="#ffe09a" stroke-width="1.500" fill="none" stroke-linecap="round" opacity=".8"/>' for y in range(-1,n))
    k='' if not knot else f'''<g transform="translate(0 {h-33})"><g stroke="{INK}" stroke-width="7.600" stroke-linejoin="round" fill="{INK}"><path d="{K}"/><rect x="20.300" y="46" width="11.600" height="20.500" rx="5.800"/></g>
<path d="{K}" fill="url(#k)"/><path d="M15 46C18 50 21 50 23.500 46.500C25 44.500 27.500 44.500 29 46.500C31.500 50 34.500 50 37.500 46" stroke="#a35d1c" stroke-width="2" fill="none" stroke-linecap="round"/>
<path d="M26 45.500C23 42.500 21 39 20.500 36M26.300 45.500C29 42.500 31 39 31.500 36" stroke="#b56c22" stroke-width="1.600" fill="none" stroke-linecap="round"/>
<path d="M15.800 41Q17 37.500 19.300 36.500M33.500 37.500Q35.500 39 36 41" stroke="#ffe8ae" stroke-width="2" fill="none" stroke-linecap="round"/>
<rect x="20.300" y="46" width="11.600" height="20.500" rx="5.800" fill="url(#e)" stroke="#8a4a18" stroke-width="1"/><path d="M21.500 56Q26 55 30.500 51M21.500 62Q26 61 30.500 57" stroke="#a35d1c" stroke-width="1.700" fill="none" stroke-linecap="round"/><path d="M23.500 50V54" stroke="#ffe8ae" stroke-width="1.800" stroke-linecap="round"/></g>'''
    H=h+(39 if knot else 0)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="6 0 40 {H}" width="200" height="{H*5}"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#d98e35"/><stop offset=".35" stop-color="#ffc864"/><stop offset=".7" stop-color="#f3ab48"/><stop offset="1" stop-color="#c4762a"/></linearGradient>
<radialGradient id="k" cx=".5" cy=".3" r=".75"><stop offset="0" stop-color="#ffd27a"/><stop offset=".6" stop-color="#f3ab48"/><stop offset="1" stop-color="#c4762a"/></radialGradient><linearGradient id="e" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffc864"/><stop offset=".6" stop-color="#eda03f"/><stop offset="1" stop-color="#c8693a"/></linearGradient>
<clipPath id="c"><rect x="20" y="0" width="12.200" height="{h+4}"/></clipPath></defs>
<rect x="16.300" y="-9" width="19.600" height="{h+13}" fill="{INK}"/><rect x="20" y="-9" width="12.200" height="{h+13}" fill="url(#g)"/><g clip-path="url(#c)">{tw}</g>{k}</svg>'''
K='M26 35.500C29 33.500 34.500 34.200 37 38C39.500 42 39 48 35.500 50C32 52 28 50 26 47.500C24 50 20 52 16.500 50C13 48 12.500 42 15 38C17.500 34.200 23 33.500 26 35.500Z'
open('rope.svg','w').write(rope(66,True))
