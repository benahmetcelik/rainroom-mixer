"""Play feature graphic 1024x500: the icon's gradient, the app icon, name + one line in Manrope (OFL). Run from repo root."""
import sys
from PIL import Image, ImageDraw, ImageFont
W, H = 1024, 500
a, b = (0x4F, 0x6B, 0xED), (0x1E, 0x1B, 0x5E)
g = Image.new('RGB', (W, H))
px = g.load()
for y in range(H):
    for x in range(W):
        t = min(1, max(0, (x / W) * 0.35 + (y / H) * 0.65))
        px[x, y] = tuple(round(a[i] * (1 - t) + b[i] * t) for i in range(3))
icon = Image.open('tools/art/icon/v2_icon_1024.png').convert('RGB').resize((300, 300), Image.LANCZOS)
m = Image.new('L', (1200, 1200), 0)
ImageDraw.Draw(m).rounded_rectangle([0, 0, 1199, 1199], radius=264, fill=255)
g.paste(icon, (72, 100), m.resize((300, 300), Image.LANCZOS))
d = ImageDraw.Draw(g)
title = ImageFont.truetype('assets/fonts/Manrope-Bold.ttf', 64)
sub = ImageFont.truetype('assets/fonts/Manrope-Medium.ttf', 30)
line = sys.argv[1] if len(sys.argv) > 1 else 'Mix rain, wind and fan sounds'
line2 = sys.argv[2] if len(sys.argv) > 2 else 'with a fade-out sleep timer'
d.text((420, 160), 'Rainroom Mixer', font=title, fill='white')
d.text((420, 262), line, font=sub, fill=(0xE0, 0xE6, 0xFF))
d.text((420, 304), line2, font=sub, fill=(0xE0, 0xE6, 0xFF))
g.save('Store/graphics/feature_1024x500.png')
