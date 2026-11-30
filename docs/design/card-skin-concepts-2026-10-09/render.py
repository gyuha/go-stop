from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import shutil
P=Path(__file__).resolve().parent
SRC=P.parents[2]/'assets/cards'
ids=[1,6,17,22,29,37,43,45]
labels=['1월 소나무 · 광','2월 매화 · 홍단','5월 붓꽃 · 열끗','6월 모란 · 청단','8월 억새 · 광','10월 단풍 · 열끗','11월 오동 · 피','12월 버들 · 비광']
names=['동글 꽃놀이','한지 채색','꽃패 친구들']
keys=['01-flower-play','02-hanji','04-flower-friends']
font=lambda s:ImageFont.truetype('/System/Library/Fonts/AppleSDGothicNeo.ttc',s)
cards=[[Image.open(P/key/f'{n:02}.png').convert('RGBA') for n in ids] for key in keys]
cmp=Image.new('RGB',(1760,1660),'#eff0ec');d=ImageDraw.Draw(cmp)
d.text((35,25),'맞고 카드 스킨 · 같은 8패, 세 가지 방향',font=font(38),fill='#14232a')
for t,row in enumerate(cards):
 y=110+t*510;d.text((35,y),names[t],font=font(30),fill='#14232a')
 for i,c in enumerate(row):
  x=35+i*215;small=c.resize((184,285),Image.Resampling.LANCZOS);cmp.paste(small,(x,y+65),small)
  d.text((x,y+360),labels[i],font=font(17),fill='#14232a')
cmp.save(P/'comparison.png')
shutil.copy2(P/'comparison.png',P/'comparison-three-preserved.png')
allrows=[[Image.open(SRC/f'{n:02}.png').convert('RGBA') for n in ids]]+cards
qa=Image.new('RGB',(1120,1050),'#dddeda');d=ImageDraw.Draw(qa)
d.text((20,15),'실제 표시 크기 · 102×158 / 82×126 / 63×98',font=font(25),fill='#14232a')
for t,row in enumerate(allrows):
 y=65+t*240;d.text((20,y),(['원본']+names)[t],font=font(22),fill='#14232a')
 for i,c in enumerate(row):
  x=20+i*137;c=c.resize((102,158),Image.Resampling.LANCZOS);qa.paste(c,(x,y+35),c)
  d.text((x,y+200),f'{ids[i]:02}',font=font(16),fill='#14232a')
qa.save(P/'readability-hand.png')
for sz,title in [((82,126),'floor'),((63,98),'capture')]:
 qa=Image.new('RGB',(930,650),'#dddeda');d=ImageDraw.Draw(qa)
 d.text((20,15),f'1:1 · {sz[0]}×{sz[1]} px',font=font(24),fill='#14232a')
 for t,row in enumerate(allrows):
  y=65+t*145;d.text((20,y),(['원본']+names)[t],font=font(18),fill='#14232a')
  for i,c in enumerate(row):
   c=c.resize(sz,Image.Resampling.LANCZOS);qa.paste(c,(160+i*95,y),c)
 qa.save(P/f'readability-{title}.png')
