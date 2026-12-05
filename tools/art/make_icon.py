# Rainroom Mixer icon: roof ridge + rain drops over deep-blue gradient. Own work (PIL).
from PIL import Image, ImageDraw, ImageFilter
import sys
S=1024; out=sys.argv[1]
img=Image.new("RGB",(S,S))
px=img.load()
for y in range(S):
    t=y/S
    c=(int(14+30*t),int(24+50*t),int(70+70*t))
    for x in range(S): px[x,y]=c
d=ImageDraw.Draw(img,"RGBA")
# roof (triangle) with plank lines
d.polygon([(130,640),(512,330),(894,640)],fill=(30,40,80,255))
d.polygon([(130,640),(512,330),(894,640),(894,700),(130,700)],fill=(38,52,100,255))
for i in range(5):
    y=420+i*55
    d.line([(512-(y-330)*1.23,y),(512+(y-330)*1.23,y)],fill=(90,120,190,140),width=6)
d.rectangle([130,690,894,720],fill=(25,34,70,255))
# drops
def drop(cx,cy,r,col):
    d.ellipse([cx-r,cy-r+r*0.3,cx+r,cy+r+r*0.3],fill=col)
    d.polygon([(cx,cy-r*1.9),(cx-r*0.92,cy+r*0.05),(cx+r*0.92,cy+r*0.05)],fill=col)
for (x,y,r,a) in [(512,170,58,255),(300,250,36,220),(730,230,40,230),(180,420,26,170),(850,430,28,180),(420,90,22,160),(640,120,24,170)]:
    drop(x,y,r,(150,205,255,a))
# ripple at bottom
for r,a in [(150,200),(210,130),(270,70)]:
    d.ellipse([512-r,830-r*0.28,512+r,830+r*0.28],outline=(150,205,255,a),width=9)
img.save(out)
