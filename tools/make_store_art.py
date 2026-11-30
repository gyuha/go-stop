#!/usr/bin/env python3
"""Google Play 홍보 이미지 생성. 사용: python3 tools/make_store_art.py
입력: output/store/raw/0N_*.png (실제 게임 캡처), assets/title_screen/menu_v2 (로고·인물·배경)
출력: output/store/final/shot_01~08.png (1080x1920), feature_1024x500.png
글꼴: output/store/fonts/Jua-Regular.ttf (SIL OFL 1.1, OFL.txt 동봉). 문구 출처: docs/13-store-listing.md 3·4절.
원본 캡처는 축소(+04번 확대 컷)만 하고 다시 그리지 않는다."""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
RAW = os.path.join(ROOT, "output/store/raw")
OUT = os.path.join(ROOT, "output/store/final")
FONT = os.path.join(ROOT, "output/store/fonts/Jua-Regular.ttf")
TS = os.path.join(ROOT, "assets/title_screen/menu_v2")
W, H = 1080, 1920
GOLD = (255, 214, 102)
CREAM = (255, 244, 220)
LACQUER = (120, 18, 24)

# (원본, 제목, 보조, 색조(R,G,B 가산))
SHOTS = [
    ("01_title", "우리 동네 사람들과 맞고 한 판!", "혼자서도 언제든 즐기는 정통 맞고", (0, 0, 0)),
    ("02_lobby", "15명의 상대가 기다려요", "레벨이 오를수록 판돈도 실력도 쑥쑥", (0, 6, 0)),
    ("03_play", "정통 맞고 규칙 그대로", "뻑·쪽·따닥·폭탄·흔들기·총통까지", (0, 0, 0)),
    ("04_combo", "족보 완성의 짜릿함", "고도리·홍단·청단·광", (8, 0, 0)),
    ("05_special", "터지는 순간, 손맛이 다르다", "붓글씨 연출과 효과음", (8, 0, 0)),
    ("06_gostop", "고? 스톱? 선택은 내 몫", "지금 스톱하면 몇 점인지 바로 보여 줘요", (0, 6, 0)),
    ("07_result", "점수 내역을 한눈에", "배수·박까지 정확한 정산", (0, 0, 0)),
    ("08_recharge", "머니가 떨어져도 걱정 없이", "무료 충전, 하루 5번", (0, 6, 0)),
]


def font(size):
    return ImageFont.truetype(FONT, size)


def fit(draw, text, max_w, size, min_size=40):
    while size > min_size and draw.textlength(text, font=font(size)) > max_w:
        size -= 2
    return font(size)


def backdrop(w, h, tint=(0, 0, 0), focus=0.35):
    """게임 타이틀 배경을 흐리게 깔고 청록·옻칠 톤으로 어둡게 덮는다."""
    bg = Image.open(os.path.join(TS, "background.png")).convert("RGB")
    s = max(w / bg.width, h / bg.height)
    bg = bg.resize((int(bg.width * s) + 1, int(bg.height * s) + 1), Image.LANCZOS)
    x = (bg.width - w) // 2
    y = int((bg.height - h) * focus)
    bg = bg.crop((x, y, x + w, y + h)).filter(ImageFilter.GaussianBlur(14))
    veil = Image.new("RGB", (w, h), (10 + tint[0], 52 + tint[1], 46 + tint[2]))
    return Image.blend(bg, veil, 0.80)


def dotted_text(img, cx, cy, text, f, fill, stroke, sw):
    """Jua 에 가운뎃점(·) 글리프가 없어 '·' 는 같은 크기의 점 도형으로 그린다(문구는 그대로)."""
    parts = text.split("·")
    d = ImageDraw.Draw(img)
    gap = int(f.size * 0.55)
    widths = [d.textlength(t, font=f) for t in parts]
    total = sum(widths) + gap * (len(parts) - 1)
    x = cx - total / 2
    r = max(4, f.size // 11)
    for i, t in enumerate(parts):
        d.text((x, cy), t, font=f, fill=fill, anchor="lm", stroke_width=sw, stroke_fill=stroke)
        x += widths[i]
        if i < len(parts) - 1:
            mx = x + gap / 2
            d.ellipse((mx - r - sw, cy - r - sw, mx + r + sw, cy + r + sw), fill=stroke)
            d.ellipse((mx - r, cy - r, mx + r, cy + r), fill=fill)
            x += gap


def stroke_text(img, xy, text, f, fill, stroke, sw, anchor="mm"):
    d = ImageDraw.Draw(img)
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).text((xy[0], xy[1] + 6), text, font=f, fill=(0, 0, 0, 150), anchor=anchor,
                            stroke_width=sw, stroke_fill=(0, 0, 0, 150))
    sh = sh.filter(ImageFilter.GaussianBlur(5))
    img.paste(sh, (0, 0), sh)
    d.text(xy, text, font=f, fill=fill, anchor=anchor, stroke_width=sw, stroke_fill=stroke)


def rounded_shadowed(base, im, pos, radius, border=None, shadow=60):
    """둥근 모서리 + 은은한 그림자 + 선택적 금 테두리로 얹는다(내용은 그대로)."""
    im = im.convert("RGB")
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, im.width - 1, im.height - 1), radius, fill=255)
    pad = shadow * 2
    sh = Image.new("RGBA", (im.width + pad * 2, im.height + pad * 2), (0, 0, 0, 0))
    sm = Image.new("L", sh.size, 0)
    ImageDraw.Draw(sm).rounded_rectangle((pad, pad + 14, pad + im.width, pad + im.height + 14), radius, fill=150)
    sm = sm.filter(ImageFilter.GaussianBlur(shadow // 2))
    sh.putalpha(sm)
    base.paste(sh, (pos[0] - pad, pos[1] - pad), sh)
    if border:
        d = ImageDraw.Draw(base)
        d.rounded_rectangle((pos[0] - 6, pos[1] - 6, pos[0] + im.width + 5, pos[1] + im.height + 5),
                            radius + 6, fill=border)
    base.paste(im, pos, mask)


def band(img):
    """위쪽 제목 띠: 붉은 옻칠 그라데이션 + 금 줄."""
    h = 500
    g = Image.new("RGB", (W, h))
    px = g.load()
    for y in range(h):
        t = y / h
        c = (int(150 - 60 * t), int(24 - 8 * t), int(30 - 10 * t))
        for x in range(W):
            px[x, y] = c
    # 아래로 갈수록 투명해지는 마스크로 배경과 이어 붙인다
    m = Image.new("L", (W, h))
    mp = m.load()
    for y in range(h):
        a = 235 if y < 380 else int(235 * (1 - (y - 380) / 120))
        for x in range(W):
            mp[x, y] = a
    img.paste(g, (0, 0), m)
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, W, 10), fill=GOLD)
    d.rectangle((0, 18, W, 21), fill=(190, 140, 50))
    return img


def make_shot(i, name, title, sub, tint):
    img = backdrop(W, H, tint).convert("RGB")
    band(img)
    d = ImageDraw.Draw(img)
    ft = fit(d, title, 960, 100, 60)
    stroke_text(img, (W // 2, 205), title, ft, GOLD, LACQUER, 7)
    fs = fit(d, sub, 940, 54, 36)
    dotted_text(img, W // 2, 335, sub, fs, CREAM, (40, 6, 10), 3)
    d.line((W // 2 - 90, 405, W // 2 + 90, 405), fill=GOLD, width=3)
    raw = Image.open(os.path.join(RAW, name + ".png")).convert("RGB")
    sw = 740
    sh_ = round(raw.height * sw / raw.width)
    scr = raw.resize((sw, sh_), Image.LANCZOS)
    pos = ((W - sw) // 2, 470 + (H - 470 - 40 - sh_) // 2 + 0)
    rounded_shadowed(img, scr, pos, 44, border=GOLD)
    if name == "04_combo":  # 홍단 족보가 있는 내 획득패 구역 확대(원본 그대로)
        box = (465, 1212, 755, 1432)
        zw = 480
        z = raw.crop(box).resize((zw, round(zw * (box[3] - box[1]) / (box[2] - box[0]))), Image.LANCZOS)
        zp = (W - zw - 50, 1490)
        k = sw / raw.width
        r = (pos[0] + box[0] * k, pos[1] + box[1] * k, pos[0] + box[2] * k, pos[1] + box[3] * k)
        dd = ImageDraw.Draw(img)
        dd.line(((r[0] + r[2]) / 2, r[3], (r[0] + r[2]) / 2, zp[1]), fill=GOLD, width=3)
        dd.rectangle(r, outline=GOLD, width=4)
        rounded_shadowed(img, z, zp, 28, border=GOLD, shadow=40)
    out = os.path.join(OUT, "shot_%02d.png" % i)
    img.convert("RGB").save(out, "PNG", optimize=True)
    return out


def make_feature():
    fw, fh = 1024, 500
    img = backdrop(fw, fh, (0, 0, 0), focus=0.55).convert("RGB")
    # 좌측을 어둡게 해 로고·문구 가독성 확보
    shade = Image.new("L", (fw, fh), 0)
    sp = shade.load()
    for x in range(fw):
        a = int(150 * max(0.0, 1 - x / 560))
        for y in range(fh):
            sp[x, y] = a
    img.paste(Image.new("RGB", (fw, fh), (30, 4, 8)), (0, 0), shade)
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, fw, 6), fill=GOLD)
    d.rectangle((0, fh - 6, fw, fh), fill=GOLD)
    logo = Image.open(os.path.join(TS, "title_logo.png")).convert("RGBA")
    lw = 500
    logo = logo.resize((lw, round(logo.height * lw / logo.width)), Image.LANCZOS)
    img.paste(logo, (28, 70), logo)
    sub = "혼자서도 즐기는 정통 맞고"
    f = fit(d, sub, 470, 44, 30)
    stroke_text(img, (28 + lw // 2, 70 + logo.height + 50), sub, f, CREAM, (40, 6, 10), 4)
    # 인물: 타이틀 화면과 같은 5명, 뒤→앞 순서로 겹쳐 놓고 아래는 판 가장자리에서 자른다
    chars = [("choi_master", 640, 60, 330), ("wang_queen", 800, 40, 330), ("park_boss", 560, 190, 320),
             ("kang_coach", 700, 190, 330), ("bok_sun", 860, 190, 330)]
    layer = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
    for n, cx, top, size in chars:
        c = Image.open(os.path.join(TS, "characters", n + ".png")).convert("RGBA").resize((size, size), Image.LANCZOS)
        shadow = Image.new("RGBA", c.size, (0, 0, 0, 0))
        shadow.putalpha(c.split()[3].point(lambda v: v * 0.55))
        shadow = shadow.filter(ImageFilter.GaussianBlur(8))
        layer.alpha_composite(shadow, (cx - size // 2 + 4, top + 10))
        layer.alpha_composite(c, (cx - size // 2, top))
    img.paste(layer, (0, 0), layer)
    d = ImageDraw.Draw(img)
    d.rectangle((0, fh - 6, fw, fh), fill=GOLD)
    out = os.path.join(OUT, "feature_1024x500.png")
    img.convert("RGB").save(out, "PNG", optimize=True)
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    outs = [make_shot(i + 1, *s) for i, s in enumerate(SHOTS)]
    outs.append(make_feature())
    for o in outs:
        im = Image.open(o)
        print("%s %s %s %.0fKB" % (os.path.basename(o), im.size, im.mode, os.path.getsize(o) / 1024))


if __name__ == "__main__":
    main()
