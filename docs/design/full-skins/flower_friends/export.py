from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import json,hashlib
P=Path(__file__).parent;OUT=P/'flower_friends';OUT.mkdir(exist_ok=True)
APPROVED=Path('/Users/gyuha/Documents/Codex/2026-10-10/task/card-skin-concepts/04-flower-friends')
REP={1,6,17,22,29,37,43,45}
def find_boxes(im,rows):
 w,h=im.size;pix=im.load();on=bytearray(w*h)
 for y in range(h):
  for x in range(w):
   r,g,b=pix[x,y][:3]
   on[y*w+x]=int(r>160 and r>g*1.35 and r>b*1.25)
 boxes=[]
 for y in range(h):
  for x in range(w):
   k=y*w+x
   if on[k]!=1:continue
   stack=[k];on[k]=0;left=right=x;top=bottom=y;count=0
   while stack:
    z=stack.pop();xx=z%w;yy=z//w;count+=1;left=min(left,xx);right=max(right,xx);top=min(top,yy);bottom=max(bottom,yy)
    for zz in (z-1 if xx>0 else -1,z+1 if xx<w-1 else -1,z-w if yy>0 else -1,z+w if yy<h-1 else -1):
     if zz>=0 and on[zz]:on[zz]=0;stack.append(zz)
   bw=right-left+1;bh=bottom-top+1
   if bw>w/4*.6 and bh>h/rows*.65 and .45<bw/bh<.8:boxes.append((left,top,right+1,bottom+1))
 if len(boxes)!=rows*4:raise ValueError((len(boxes),boxes))
 return sorted(boxes,key=lambda b:(round(b[1]/(h/rows)),b[0]))
def export(im,box,name):
 c=im.crop(box).resize((204,316),Image.Resampling.LANCZOS).convert('RGBA')
 mask=Image.new('L',c.size);ImageDraw.Draw(mask).rounded_rectangle((0,0,203,315),radius=16,fill=255);c.putalpha(mask);c.save(OUT/(name+'.png'))
manifest=[]
for q in range(4):
 im=Image.open(P/f'generated-{q+1}.png').convert('RGB');boxes=find_boxes(im,3)
 for i,box in enumerate(boxes):
  n=q*12+i+1
  if n in REP:
   c=Image.open(APPROVED/f'{n:02}.png');c.resize((204,316),Image.Resampling.LANCZOS).save(OUT/f'{n:02}.png')
  else:export(im,box,f'{n:02}')
  manifest.append({'file':f'{n:02}.png','id':n-1,'source':'approved representative' if n in REP else f'generated-{q+1}.png','sheet_box':box})
im=Image.open(P/'generated-extras.png').convert('RGB')
for box,n in zip(find_boxes(im,1),['49','50','51','back']):
 export(im,box,n);manifest.append({'file':n+'.png','source':'generated-extras.png','sheet_box':box})
cards=[f'{n:02}' for n in range(1,52)]+['back']
font=ImageFont.truetype('/System/Library/Fonts/AppleSDGothicNeo.ttc',14)
for size,label in [((102,158),'hand'),((82,126),'floor'),((63,98),'capture')]:
 w,h=size;atlas=Image.new('RGB',(13*(w+10),4*(h+25)),'#e2e3df');d=ImageDraw.Draw(atlas)
 for i,n in enumerate(cards):
  c=Image.open(OUT/(n+'.png')).resize(size,Image.Resampling.LANCZOS);x=i%13*(w+10);y=i//13*(h+25);atlas.paste(c,(x,y),c);d.text((x,y+h+2),n,font=font,fill='black')
 atlas.save(P/f'atlas-{label}.png')
(P/'mapping.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
print('exported',len(list(OUT.glob('*.png'))))
