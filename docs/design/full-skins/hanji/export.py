from PIL import Image, ImageDraw
from pathlib import Path
import json, hashlib
P=Path(__file__).parent
OUT=P/'cards'; OUT.mkdir(exist_ok=True)
# Crops measured from actual generated sheets. Original approved representatives stay intact.
grids={1:('01',[0,256,503,752,1008],[0,459,905,1358]),13:('13fix',None,None),25:('25fix',None,None),37:('37',[0,291,582,873,1164],[0,449,899,1351])}
for start,(name,xs,ys) in grids.items():
 im=Image.open(P/f'generated-{name}.png').convert('RGBA')
 if xs is None: xs=[round(im.width*k/4) for k in range(5)]
 if ys is None: ys=[round(im.height*k/3) for k in range(4)]
 for k in range(12):
  c=im.crop((xs[k%4],ys[k//4],xs[k%4+1],ys[k//4+1])).resize((204,316),Image.Resampling.LANCZOS)
  mask=Image.new('L',c.size);ImageDraw.Draw(mask).rounded_rectangle((0,0,203,315),radius=12,fill=255);c.putalpha(mask)
  c.save(OUT/f'{start+k:02}.png')
im=Image.open(P/'generated-extras.png').convert('RGBA')
for k,n in enumerate(['49','50','51','back']):
 c=im.crop((round(im.width*k/4),0,round(im.width*(k+1)/4),im.height)).resize((204,316),Image.Resampling.LANCZOS)
 mask=Image.new('L',c.size);ImageDraw.Draw(mask).rounded_rectangle((0,0,203,315),radius=12,fill=255);c.putalpha(mask);c.save(OUT/f'{n}.png')
for n in [1,6,17,22,29,37,43,45]:
 c=Image.open(f'/Users/gyuha/workspace/matgo/docs/design/card-skin-concepts-2026-10-09/02-hanji/{n:02}.png').convert('RGBA').resize((204,316),Image.Resampling.LANCZOS);c.save(OUT/f'{n:02}.png')
names=[f'{n:02}' for n in range(1,52)]+['back']
for size,label in [((102,158),'hand'),((82,126),'floor'),((63,98),'capture')]:
 w,h=size; atlas=Image.new('RGB',(13*(w+6),4*(h+20)),(210,210,210));d=ImageDraw.Draw(atlas)
 for k,n in enumerate(names):
  c=Image.open(OUT/f'{n}.png');c.thumbnail(size,Image.Resampling.LANCZOS);x=k%13*(w+6);y=k//13*(h+20);atlas.paste(c,(x,y),c);d.text((x,y+h),n,fill='black')
 atlas.save(P/f'qa-{label}.png')
data=json.loads(Path('/Users/gyuha/workspace/matgo/data/cards.json').read_text())
for d in data: d['file']=f"{d['image']:02}.png";d['source']='approved-representative' if d['image'] in [1,6,17,22,29,37,43,45] else 'image_gen unique cell'
data += [{'file':'51.png','meaning':'bomb dummy'},{'file':'back.png','meaning':'card back'}]
(P/'mapping.json').write_text(json.dumps(data,ensure_ascii=False,indent=2))
assert len(list(OUT.glob('*.png')))==52
assert len({hashlib.sha256((OUT/f'{n}.png').read_bytes()).hexdigest() for n in names})==52
print('52 unique RGBA 204x316 files; no duplicate cards')
