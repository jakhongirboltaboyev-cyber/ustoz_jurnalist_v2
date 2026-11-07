"""Rasterize the owner's original cubic SVG geometry; never upscale a PNG.
Dev-only Pillow is required. No runtime dependency is introduced.
"""
from pathlib import Path
import json
from PIL import Image, ImageDraw
ROOT = Path(__file__).resolve().parents[1]

def cubic(points, a, b, c):
    p = points[-1]
    for i in range(1, 81):
        t = i / 80; u = 1-t
        points.append(tuple(u**3*p[j]+3*u*u*t*a[j]+3*u*t*t*b[j]+t**3*c[j] for j in (0,1)))

def mark(size, *, transparent=False, fraction=.62):
    scale=4
    im=Image.new('RGBA',(size*scale,size*scale),(255,255,255,0 if transparent else 255))
    d=ImageDraw.Draw(im)
    blue=[(615,268)];cubic(blue,(530,295),(460,340),(460,405));blue.extend([(460,512),(560,478)]);cubic(blue,(600,465),(615,440),(615,395))
    red=[(812,128),(710,160)];cubic(red,(665,175),(640,200),(640,240));red.extend([(640,381),(740,345)]);cubic(red,(790,325),(812,290),(812,245))
    factor=size*scale*fraction/384
    def xy(ps):return [((x-636)*factor+size*scale/2,(y-320)*factor+size*scale/2) for x,y in ps]
    d.polygon(xy(blue),fill='#0a2a6b');d.polygon(xy(red),fill='#e31528')
    result=im.resize((size,size),Image.Resampling.LANCZOS)
    return result if transparent else result.convert('RGB')

def save(p,n,**kwargs):
    p=ROOT/p;p.parent.mkdir(parents=True,exist_ok=True);mark(n,**kwargs).save(p)

for density,n in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    save(Path(f'android/app/src/main/res/mipmap-{density}/ic_launcher.png'),n)
    save(Path(f'android/app/src/main/res/mipmap-{density}/ic_launcher_foreground.png'),int(n*2.25),transparent=True,fraction=.52)
    save(Path(f'android/app/src/main/res/drawable-{density}/brand_splash.png'),n*3)
app=Path('ios/Runner/Assets.xcassets/AppIcon.appiconset')
for entry in json.loads((ROOT/app/'Contents.json').read_text())['images']:
    n=round(float(entry['size'].split('x')[0])*float(entry['scale'].rstrip('x')))
    save(app/entry['filename'],n)
for multiple in [1,2,3]:
    save(Path('ios/Runner/Assets.xcassets/LaunchImage.imageset')/('LaunchImage'+('' if multiple==1 else f'@{multiple}x')+'.png'),168*multiple)
for n in [180,192,512]:save(Path(f'web/icons/icon-{n}.png'),n)
save(Path('web/icons/icon-maskable-512.png'),512,fraction=.52)
save(Path('web/favicon.png'),32)
print('Vector-derived icons rendered, including opaque 1024 App Store icon')
