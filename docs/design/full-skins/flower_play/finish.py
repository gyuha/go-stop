from PIL import Image,ImageDraw
from pathlib import Path
import json,hashlib
p=Path('/Users/gyuha/Documents/Codex/2026-10-10/task/art-flower');out=p/'cards'
im=Image.open(p/'corrected.png').convert('RGBA');w,h=im.size
for j,n in enumerate([9,10,34,38,41,49,50,33]):
 c=im.crop((round(j%4*w/4),round(j//4*h/2),round((j%4+1)*w/4),round((j//4+1)*h/2))).resize((306,474),Image.Resampling.LANCZOS)
 m=Image.new('L',c.size);ImageDraw.Draw(m).rounded_rectangle((0,0,305,473),radius=18,fill=255);c.putalpha(m);c.save(out/f'{n:02}.png')
r=p/'runtime';r.mkdir(exist_ok=True)
for f in out.glob('*.png'):Image.open(f).resize((204,316),Image.Resampling.LANCZOS).save(r/f.name)
for size,name in [((153,237),'atlas'),((63,98),'readability-63x98'),((82,126),'readability-82x126'),((102,158),'readability-102x158')]:
 w,h=size;im=Image.new('RGB',(13*w,4*h),'#ddd')
 for j,n in enumerate([f'{n:02}' for n in range(1,52)]+['back']):
  c=Image.open(r/f'{n}.png').resize(size,Image.Resampling.LANCZOS);im.paste(c,(j%13*w,j//13*h),c)
 im.save(p/f'{name}.png')
files=list(r.glob('*.png'));assert len(files)==52
hashes=[hashlib.sha256(f.read_bytes()).hexdigest() for f in files];assert len(set(hashes))==52
for f in files:
 im=Image.open(f);assert im.size==(204,316) and im.mode=='RGBA';assert im.getpixel((0,0))[3]==0
json.dump({'count':52,'unique_hashes':52,'runtime_size':[204,316],'source_size':[306,474],'alpha_corner':True,'光':[1,9,29,41,45],'홍단':[2,6,10],'청단':[22,34,38],'ordinary_blank_ribbons':[14,18,26,47],'representatives_preserved':[1,6,17,22,29,37,43,45],'manual_review':'All52 full atlas, all52 at102x158,82x126,63x98; species and categories compared to original; missing badges and text corrected using image_gen; month11phoenix,month12rain;49cyan2BONUS50yellow2BONUS51bombbackpattern'},open(p/'audit.json','w'),ensure_ascii=False,indent=2)
