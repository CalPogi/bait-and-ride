"""Three ways to hang Shop, Tank and Sell on ropes, and the Index book with a white fish."""
from kit import *
S=[("Shop","ui-shop","#FF6B6B","#F03A47","#A8152B"),("Tank","ui-tank","#5FE36B","#24B84A","#0E7A33"),("Sell","coins","#FFD84A","#FFAE1A","#C46A00")]
I="#3A1620"
def b(w,h,r,a,c,d,inner,lip=12,**k):
    return f'<div style="{st(position="relative",width=w,height=h,box_sizing="border-box",border=f"7px solid {I}",border_radius=r,background=f"linear-gradient({a},{c})",box_shadow=f"inset 0 -{lip}px 0 {d}, inset 0 5px 0 rgba(255,255,255,.65), 0 7px 0 rgba(20,20,60,.25)",flex_shrink=0,**k)}"><div style="{st(position="absolute",left=14,right=14,top=9,height=(h-lip)*.3,border_radius=r,background="linear-gradient(rgba(255,255,255,.6),rgba(255,255,255,.06))")}"></div>{inner}</div>'
def t(x,s): return text(x,s,w=13)
R=lambda x,h: at(x,-h+12,f'<img src="img/rope.png" style="height:{h}px;display:block;object-fit:cover;object-position:bottom">',z_index=0)
def hang(w,h,r,a,c,d,inner,xs): return box("".join(R(x,120) for x in xs)+box(b(w,h,r,a,c,d,inner),position="relative",z_index=1),position="relative",flex_shrink=0)
def A(n,p,a,c,d): return hang(310,122,32,a,c,d,at(-16,-22,icon(p,138))+at(128,22,t(n,60)),(26,254))
def B(n,p,a,c,d): return hang(210,186,38,a,c,d,at(33,-8,icon(p,130))+at(0,104,t(n,56),w=196,text_align="center"),(14,146))
def C(n,p,a,c,d): return hang(280,112,34,a,c,d,at(0,14,t(n,66),w=266,text_align="center"),(22,206))
fish=lambda s:f'<svg width="{s}" height="{s*.72}" viewBox="0 0 100 72" style="display:block"><path d="M64 36C78 18 92 12 96 14c-5 9-7 15-7 22s2 13 7 22C92 60 78 54 64 36Z" fill="#fff"/><path d="M34 14C42 2 56 2 62 6c-4 5-6 9-6 14ZM40 57c5 9 14 12 20 9-3-4-5-7-5-11Z" fill="#fff"/><ellipse cx="40" cy="36" rx="34" ry="23" fill="#fff"/><circle cx="24" cy="31" r="5" fill="#1C5FBF"/><path d="M36 22c7 8 7 20 0 28" fill="none" stroke="#1C5FBF" stroke-width="4" stroke-linecap="round"/></svg>'
book=f'<div style="position:relative;width:250px;height:250px"><svg width="250" height="250" viewBox="0 0 250 250"><g stroke="{I}" stroke-width="9" stroke-linejoin="round"><path d="M52 42 216 22 232 200 70 224Z" fill="#fff" stroke="#fff" stroke-width="24"/><path d="M52 42 216 22 232 200 70 224Z" fill="#1559B5"/><path d="M64 196 226 176 232 200 74 226Z" fill="#FFF6E0"/><path d="M42 40 204 20 222 178 62 200Q52 202 50 190Z" fill="#2F8DF5"/><path d="M42 40 66 37 84 197 62 200Q52 202 50 190Z" fill="#1559B5"/></g><path d="M84 46 194 32" stroke="#9AD0FF" stroke-width="9" stroke-linecap="round"/></svg><div style="position:absolute;left:82px;top:72px;transform:rotate(-7deg)">{fish(118)}</div></div>'
SKY="linear-gradient(#3FA2FF,#8FD6FF)"
def band(l,f,h): return box(row(text(l,64,width=70),*[f(*q) for q in S],gap=44,align_items="flex-start",padding="78px 0 0 30px"),width=1180,height=h,overflow="hidden",background=SKY,border_radius=18,box_sizing="border-box")
left=col(band("A",A,240),band("B",B,300),band("C",C,226),gap=12)
right=box(book+t("Index",64),width=330,background=SKY,border_radius=18,display="flex",flex_direction="column",align_items="center",justify_content="center")
page=box(row(left,right,gap=12,align_items="stretch"),width=1546,height=814,box_sizing="border-box",padding=12,background="#12305A",font_family=FONT)
screen("Btn","buttons",page,1546,814)
