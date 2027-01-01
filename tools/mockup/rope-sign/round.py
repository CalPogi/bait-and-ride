def disc(top,low,ring,rim,ink):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 146 146" width="438" height="438"><defs><linearGradient id="b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{low}"/></linearGradient><linearGradient id="q" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{ring}"/><stop offset="1" stop-color="{rim}"/></linearGradient></defs>
<circle cx="73" cy="73" r="71" fill="{ink}"/><circle cx="73" cy="73" r="65.500" fill="{rim}"/><circle cx="73" cy="71" r="63.500" fill="url(#q)"/><circle cx="73" cy="72" r="57.500" fill="url(#b)"/>
<g stroke="#fff" stroke-width="6.500" stroke-linecap="butt" fill="none" opacity=".92"><path d="M26.500 37.500A58 58 0 0 1 34.500 29"/><path d="M37.500 26.600A58 58 0 0 1 41 24.300" opacity=".75"/></g></svg>'''
open('round.svg','w').write(disc('#4a97f7','#2f7df0','#7fc0ff','#2a6fe0','#12285a'))
open('round-on.svg','w').write(disc('#ffb13d','#f5820f','#ffdc8a','#dd6d0c','#12285a'))
open('jump.svg','w').write('''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 84 90" width="336" height="360"><defs><linearGradient id="a" x1="0" y1="0" x2="0" y2="1"><stop offset=".5" stop-color="#fff"/><stop offset="1" stop-color="#dfe9f8"/></linearGradient></defs>
<path id="p" d="M42 10L72 41Q74 46 68 46L56 46L56 76Q56 80 52 80L32 80Q28 80 28 76L28 46L16 46Q10 46 12 41Z" fill="#12285a" stroke="#12285a" stroke-width="16" stroke-linejoin="round"/>
<path d="M42 10L72 41Q74 46 68 46L56 46L56 76Q56 80 52 80L32 80Q28 80 28 76L28 46L16 46Q10 46 12 41Z" fill="url(#a)" stroke="url(#a)" stroke-width="6" stroke-linejoin="round"/></svg>''')
