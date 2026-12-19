import sys
from PIL import Image,ImageDraw
W=1024; im=Image.new('RGB',(W,W)); d=ImageDraw.Draw(im)
def band(y0,y1,c): d.rectangle([0,y0,W-1,y1-1],fill=c)
for i,c in enumerate(['#c9a27a','#b5835a','#9a6a45','#b9a48c']): band(i*128,(i+1)*128,c)
band(512,576,'#dcbf8a'); band(576,704,'#7d5638'); band(704,768,'#c8433a'); band(768,832,'#f1e7d2')
for x in range(-64,1088,32): d.line([x,575,x+64,512],fill='#a8834f',width=4)
for i in range(8):
    x=i*128; y=832
    if i<3:
        d.rectangle([x,y,x+127,y+127],fill='#7d5638'); d.ellipse([x+2,y+2,x+125,y+125],fill='#d9b386',outline='#6b4529',width=6)
        for r in (44,30,16): d.ellipse([x+64-r,y+64-r,x+64+r,y+64+r],outline='#a87a50',width=3)
    elif i<6:
        d.rectangle([x,y,x+127,y+127],fill='#d0a878')
        for r in (50,34,18): d.ellipse([x+64-r,y+64-r,x+64+r,y+64+r],outline='#a87a50',width=4)
    elif i==6: d.rectangle([x,y,x+127,y+127],fill='#e2a92f')
    else: d.rectangle([x,y,x+127,y+127],fill='#3b3f46')
d.rectangle([0,960,1023,1023],fill='#f4ead6')
for k in range(8): d.rectangle([k*128,960,k*128+63,1023],fill='#d2453b')
im.save('trimA-guide.png')
