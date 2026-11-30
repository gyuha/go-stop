"""Verify full card sets without third-party dependencies."""
from pathlib import Path
import hashlib,json,struct,subprocess
ROOT=Path(__file__).resolve().parents[1]
KEYS=['flower_play','hanji','flower_friends']
FILES=[f'{i:02}.png' for i in range(1,52)]+['back.png']
errors=[];skins={}
if (ROOT/'assets/cards/skins'/'night').exists():errors.append('removed deck still exists')
for key in KEYS:
 folder=ROOT/'assets/cards/skins'/key;hashes={}
 for name in FILES:
  p=folder/name
  if not p.is_file():errors.append(f'{key}/{name}: missing');continue
  b=p.read_bytes()
  if b[:8]!=b'\x89PNG\r\n\x1a\n':errors.append(f'{key}/{name}: not PNG');continue
  w,h=struct.unpack('>II',b[16:24]);color=b[25]
  if (w,h)!=(204,316):errors.append(f'{key}/{name}: size {w}x{h}')
  if color!=6:errors.append(f'{key}/{name}: not RGBA')
  hashes[name]=hashlib.sha256(b).hexdigest()
 if len(set(hashes.values()))!=len(hashes):errors.append(f'{key}: duplicate card bytes')
 skins[key]={'count':len(hashes),'hashes':hashes}
original=[]
for name in FILES:
 p=ROOT/'assets/cards'/name
 before=subprocess.check_output(['git','show','HEAD:assets/cards/'+name],cwd=ROOT)
 if p.read_bytes()!=before:errors.append(f'original {name}: changed')
 original.append(name)
data=json.loads((ROOT/'data/cards.json').read_text());art=json.loads((ROOT/'data/card_art.json').read_text())
for c in data:
 if Path(art['cards'][str(c['id'])]).name!=f"{c['image']:02}.png":errors.append(f"mapping mismatch id {c['id']}")
result={'skins':skins,'original_unchanged':len(original),'mapped_game_cards':len(data),'errors':errors}
print(json.dumps(result,ensure_ascii=False,indent=2))
raise SystemExit(bool(errors))
