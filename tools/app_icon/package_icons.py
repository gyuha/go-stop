"""Rebuild mobile icon assets from the two supplied Library originals (Pillow)."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageCms
import hashlib, json, math

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/app_icon'
ICC = ImageCms.ImageCmsProfile(ImageCms.createProfile('sRGB')).tobytes()
master = Image.open(OUT/'master/wooridongne-matgo-icon-master-v3.png').convert('RGB')
source = Image.open(OUT/'master/wooridongne-matgo-adaptive-foreground-source-v3.png').convert('RGBA')
assert master.size == source.size == (1254,1254)
def save(im, name):
    p=OUT/name; p.parent.mkdir(parents=True,exist_ok=True)
    im.save(p,icc_profile=ICC,optimize=True)
    return im
save(master.resize((512,512),Image.Resampling.LANCZOS).convert('RGBA'),'store/google-play-512.png')
save(master.resize((1024,1024),Image.Resampling.LANCZOS),'ios/app-store-1024.png')
for density,size in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    save(master.resize((size,size),Image.Resampling.LANCZOS),f'android/legacy/mipmap-{density}/ic_launcher.png')
save(master.resize((192,192),Image.Resampling.LANCZOS),'android/legacy-192.png')
# Ignore stray near-transparent source pixels when determining artwork geometry.
alpha=source.getchannel('A'); bbox=alpha.point(lambda v:255 if v>127 else 0).getbbox()
assert bbox == (39,55,1236,1222), bbox
cropped=source.crop(bbox)
new_size=(256,round(cropped.height*256/cropped.width))
cropped=cropped.resize(new_size,Image.Resampling.LANCZOS)
fg=Image.new('RGBA',(432,432)); position=((432-new_size[0])//2,(432-new_size[1])//2)
fg.alpha_composite(cropped,position)
bg=Image.new('RGB',(432,432),'#007985')
save(fg,'android/adaptive-foreground-432.png'); save(bg,'android/adaptive-background-432.png')
# Theme uses alpha only: character silhouette with clear glasses and card outlines.
mask=fg.getchannel('A').point(lambda v:255 if v>127 else 0)
d=ImageDraw.Draw(mask)
sx=new_size[0]/(bbox[2]-bbox[0]); sy=new_size[1]/(bbox[3]-bbox[1]); x0,y0=position
def mapped(points):
    return [(x0+round((x-bbox[0])*sx), y0+round((y-bbox[1])*sy)) for x,y in points]
for points in [
    [(86,620),(170,572),(227,725),(174,780),(86,620)],
    [(184,539),(329,503),(354,645),(323,717),(238,711),(184,539)],
    [(375,550),(500,603),(443,781),(346,731),(375,550)],
    [(549,408),(574,410),(599,425),(628,444)],
    [(726,476),(753,466),(782,470),(814,485)],
    [(567,523),(610,524),(665,546),(711,575),(684,613),(649,638),(615,642),(591,629),(578,587),(567,523)],
    [(721,135),(827,145),(883,223),(950,173),(1042,173)],
    [(894,244),(1016,287),(1137,368)]]:
    d.line(mapped(points),fill=0,width=3,joint='curve')
mono=Image.new('RGBA',(432,432),'white'); mono.putalpha(mask)
save(mono,'android/adaptive-monochrome-432.png')
for density,size in [('mdpi',108),('hdpi',162),('xhdpi',216),('xxhdpi',324),('xxxhdpi',432)]:
    for name,im in [('foreground',fg),('background',bg),('monochrome',mono)]:
        save(im.resize((size,size),Image.Resampling.LANCZOS),f'android/resources/drawable-{density}/ic_launcher_{name}.png')
for api in [26,33]:
    p=OUT/f'android/resources/mipmap-anydpi-v{api}/ic_launcher.xml';p.parent.mkdir(parents=True,exist_ok=True)
    p.write_text('<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n  <background android:drawable="@drawable/ic_launcher_background" />\n  <foreground android:drawable="@drawable/ic_launcher_foreground" />\n'+('  <monochrome android:drawable="@drawable/ic_launcher_monochrome" />\n' if api==33 else '')+'</adaptive-icon>\n')
catalog=OUT/'ios/AppIcon.appiconset';catalog.mkdir(exist_ok=True)
entries=[]
for idiom,pt,scales in [('iphone',20,[2,3]),('iphone',29,[2,3]),('iphone',40,[2,3]),('iphone',60,[2,3]),('ipad',20,[1,2]),('ipad',29,[1,2]),('ipad',40,[1,2]),('ipad',76,[1,2]),('ipad',83.5,[2]),('ios-marketing',1024,[1])]:
    for scale in scales:
        size=round(pt*scale);name=f'icon-{size}.png'
        save(master.resize((size,size),Image.Resampling.LANCZOS),f'ios/AppIcon.appiconset/{name}')
        entries.append({'idiom':idiom,'size':f'{pt}x{pt}','scale':f'{scale}x','filename':name})
(catalog/'Contents.json').write_text(json.dumps({'images':entries,'info':{'author':'xcode','version':1}},indent=2)+'\n')
# Mask previews show the 72 dp visible viewport (outer 18 dp is effects space).
color=Image.alpha_composite(bg.convert('RGBA'),fg).crop((72,72,360,360))
themed=Image.new('RGBA',(432,432),'#D5E7D8');tint=Image.new('RGBA',(432,432),'#254B35');tint.putalpha(mask)
themed=Image.alpha_composite(themed,tint).crop((72,72,360,360))
def masked(im,kind):
    n=im.width;m=Image.new('L',(n,n));dr=ImageDraw.Draw(m)
    if kind=='circle':dr.ellipse((0,0,n-1,n-1),fill=255)
    else:
        points=[]
        for k in range(720):
            t=k*math.pi/360;c=math.cos(t);s=math.sin(t)
            points.append(((n-1)/2*(1+math.copysign(abs(c)**.5,c)),(n-1)/2*(1+math.copysign(abs(s)**.5,s))))
        dr.polygon(points,fill=255)
    im=im.copy();im.putalpha(m);return im
sheet=Image.new('RGB',(820,620),'#e6e6e6');draw=ImageDraw.Draw(sheet)
for col,(label,im) in enumerate([('Android circle',masked(color,'circle')),('Android squircle',masked(color,'squircle')),('Themed circle',masked(themed,'circle')),('Store / iOS square',master.convert('RGBA'))]):
    x=col*205+10;draw.text((x,12),label,fill='black')
    for y,size in [(44,180),(260,96),(390,48),(480,32)]:
        thumb=im.resize((size,size),Image.Resampling.LANCZOS);sheet.paste(thumb,(x,y),thumb);draw.text((x,y+size+6),f'{size}px',fill='black')
save(sheet,'preview/sizes-and-masks.png')
safe=Image.alpha_composite(bg.convert('RGBA'),fg);ImageDraw.Draw(safe).rectangle((84,84,347,347),outline='#00ffff',width=2)
save(safe,'preview/adaptive-safe-area.png')
assets=[]
for p in sorted(OUT.rglob('*.png')):
    with Image.open(p) as im:
        assets.append({'path':str(p.relative_to(OUT)),'width':im.width,'height':im.height,'mode':im.mode,'alpha_extrema':list(im.getchannel('A').getextrema()) if 'A' in im.getbands() else None,'sRGB_profile':bool(im.info.get('icc_profile')),'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()})
assert (OUT/'store/google-play-512.png').stat().st_size <= 1024*1024
fb=fg.getchannel('A').point(lambda v:255 if v>127 else 0).getbbox()
assert fb[0]>=84 and fb[1]>=84 and fb[2]<=348 and fb[3]<=348
manifest={'app_name':'우리동네 맞고','design_version':'v3-boksun-and-hwatu','status':'packaged_pending_visual_review','checked_at':'2026-10-04','bundle_id':'com.gyuha.matgo','sources':[{'library_file_id':'libfile_ce63366ba3988191bf06b496ba687914','path':'master/wooridongne-matgo-icon-master-v3.png'},{'library_file_id':'libfile_c313349d99288191a28faf16052ac6c9','path':'master/wooridongne-matgo-adaptive-foreground-source-v3.png'}],'assets':assets,'adaptive':{'source_alpha_gt_127_bbox':bbox,'foreground_alpha_gt_127_bbox':fb,'safe_box':[84,84,348,348],'background':'#007985'},'validation':{'source_pixels_reviewed':True,'png_dimensions_modes_and_play_size_verified':True,'adaptive_safe_area_verified':True,'small_and_mask_previews_reviewed':False,'godot_import_verified':False,'android_build_verified':False,'ios_build_verified':False},'configuration':{'display_names_already_match':True,'android_icon_paths_connected':False,'ios_export_present':False}}
(OUT/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
print(json.dumps({'png_count':len(assets),'source_bbox':bbox,'final_bbox':fb,'play_bytes':(OUT/'store/google-play-512.png').stat().st_size}))
