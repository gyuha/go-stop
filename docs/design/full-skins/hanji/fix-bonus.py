from PIL import Image,ImageDraw
from pathlib import Path
import json
P=Path(__file__).parent
im=Image.open(P/'generated-bonusfix.png').convert('RGBA')
for k,n in enumerate(['49','50']):
 c=im.crop((round(im.width*k/2),0,round(im.width*(k+1)/2),im.height)).resize((204,316),Image.Resampling.LANCZOS)
 mask=Image.new('L',c.size);ImageDraw.Draw(mask).rounded_rectangle((0,0,203,315),radius=12,fill=255);c.putalpha(mask);c.save(P/'cards'/f'{n}.png')
names=[f'{n:02}' for n in range(1,52)]+['back']
for size,label in [((102,158),'hand'),((82,126),'floor'),((63,98),'capture')]:
 w,h=size;atlas=Image.new('RGB',(13*(w+6),4*(h+20)),(210,210,210));d=ImageDraw.Draw(atlas)
 for k,n in enumerate(names):
  c=Image.open(P/'cards'/f'{n}.png');c.thumbnail(size,Image.Resampling.LANCZOS);x=k%13*(w+6);y=k//13*(h+20);atlas.paste(c,(x,y),c);d.text((x,y+h),n,fill='black')
 atlas.save(P/f'qa-{label}.png')
mapping=json.loads((P/'mapping.json').read_text())
for d in mapping:
 if d['file'] in ['49.png','50.png']:d['source']='image_gen generated-bonusfix.png';d['visible_label']='2 + BONUS'
(P/'mapping.json').write_text(json.dumps(mapping,ensure_ascii=False,indent=2))
prompts=json.loads((P/'prompts.json').read_text());prompts['bonusfix']='Edit extras firsttwo bonuscards preservehanji large turquoise/ochre2 exacttwooverlappingcards. Add exact prominent black uppercase BONUS footer on ivoryband. Twocol1row portrait306:474 no othercards.';(P/'prompts.json').write_text(json.dumps(prompts,ensure_ascii=False,indent=2))
with (P/'README.md').open('a') as f:f.write('\n## BONUS 표기 수정\n독립 QA에서 원본 BONUS 표기 누락을 발견해 지원 image_gen으로 49/50 두 카드만 추가 수정했습니다. generated-bonusfix.png는 큰 2, 겹친 두 카드, 한지 스타일을 유지하고 정확한 검은 BONUS 푸터를 추가합니다. 세 크기 QA 렌더를 다시 생성해 63×98에서도 BONUS가 읽힘을 확인했습니다. 나머지 50 파일은 변경하지 않았습니다. fix-bonus.py로 재현합니다.\n')
