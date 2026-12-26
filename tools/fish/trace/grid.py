from PIL import Image, ImageDraw
import sys
for n in ('clownfish','great-white'):
    im=Image.open(f'/home/user/bait-and-ride/assets/art/icons/{n}.png').convert('RGBA')
    bg=Image.new('RGBA',im.size,(150,200,150,255)); bg.alpha_composite(im)
    s=3; b=bg.resize((im.width*s,im.height*s),3).convert('RGB'); d=ImageDraw.Draw(b)
    for x in range(0,im.width,20):
        d.line([(x*s,0),(x*s,b.height)],fill=(0,160,0) if x%100 else (255,0,255),width=1)
        for y in range(0,im.height,100): d.text((x*s+1,y*s+1),str(x),fill=(0,0,255))
    for y in range(0,im.height,20):
        d.line([(0,y*s),(b.width,y*s)],fill=(0,160,0) if y%100 else (255,0,255),width=1)
        for x in range(0,im.width,100): d.text((x*s+1,y*s+1),str(y),fill=(0,0,255))
    b.save(f'grid_{n}.png')
