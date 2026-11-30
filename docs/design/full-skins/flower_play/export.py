from PIL import Image,ImageDraw
from pathlib import Path
import json,hashlib
p=Path('/Users/gyuha/Documents/Codex/2026-10-10/task/art-flower');out=p/'cards';out.mkdir(exist_ok=True)
for s in [1,13,25,37]:
 im=Image.open(p/f'generated-{s:02}.png').convert('RGBA');w,h=im.size
 ys={1:[0,450,900,1351],13:[0,496,989,1478],25:[0,494,960,1470],37:[0,464,920,1474]}[s]
 for j,n in enumerate(range(s,s+12)):
  c=im.crop((round(j%4*w/4),ys[j//4],round((j%4+1)*w/4),ys[j//4+1])).resize((306,474),Image.Resampling.LANCZOS)
  m=Image.new('L',c.size);ImageDraw.Draw(m).rounded_rectangle((0,0,305,473),radius=18,fill=255);c.putalpha(m);c.save(out/f'{n:02}.png')
im=Image.open(p/'generated-extra.png').convert('RGBA');w,h=im.size
for j,n in enumerate(['49','50','51','back']):
 c=im.crop((round(j*w/4),0,round((j+1)*w/4),h)).resize((306,474),Image.Resampling.LANCZOS)
 m=Image.new('L',c.size);ImageDraw.Draw(m).rounded_rectangle((0,0,305,473),radius=18,fill=255);c.putalpha(m);c.save(out/f'{n}.png')
for n in [1,6,17,22,29,37,43,45]:
 c=Image.open(f'/Users/gyuha/workspace/matgo/docs/design/card-skin-concepts-2026-10-09/01-flower-play/{n:02}.png').convert('RGBA').resize((306,474),Image.Resampling.LANCZOS);c.save(out/f'{n:02}.png')
for size,name in [((153,237),'atlas'),((63,98),'readability-63x98'),((82,126),'readability-82x126'),((102,158),'readability-102x158')]:
 w,h=size;im=Image.new('RGB',(13*w,4*h),'#ddd')
 for j,n in enumerate([f'{n:02}' for n in range(1,52)]+['back']):im.paste(Image.open(out/f'{n}.png').resize(size,Image.Resampling.LANCZOS),(j%13*w,j//13*h))
 im.save(p/f'{name}.png')
rows=json.load(open('/Users/gyuha/workspace/matgo/data/cards.json'))
json.dump({'skin':'flower_play','tool':'image_gen built-in','cards':rows,'extra':{'51':'bomb dummy','back':'card back'},'size':[306,474],'representatives_preserved':[1,6,17,22,29,37,43,45]},open(p/'mapping.json','w'),ensure_ascii=False,indent=2)
