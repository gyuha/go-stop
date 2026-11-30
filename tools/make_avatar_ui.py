#!/usr/bin/env python3
"""assets/avatars/<id>.png(1254x1254 원본)를 모바일용으로 줄인다.
알파 영역으로 잘라 투명 정사각 캔버스에 맞춘 뒤 ui/<id>.png(512), ui/<id>_s.png(256)로 저장한다.
결과 화면용 assets/avatars/results/<id>/player_win|player_lose.png 도 같은 방식으로 results/ui/<id>_player_win.png(512) 등으로 줄인다.
사용: python3 tools/make_avatar_ui.py   (Pillow 필요)"""
import json
import os
from PIL import Image

SRC = os.path.join(os.path.dirname(__file__), "..", "assets", "avatars")
OUT = os.path.join(SRC, "ui")
os.makedirs(OUT, exist_ok=True)
chars = json.load(open(os.path.join(SRC, "characters.json"), encoding="utf-8"))["characters"]


RESULTS = os.path.join(SRC, "results")
RESULTS_OUT = os.path.join(RESULTS, "ui")


def fit(img: Image.Image, side: int) -> Image.Image:
    img = img.copy()
    img.thumbnail((side - 8, side - 8), Image.LANCZOS)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.paste(img, ((side - img.width) // 2, side - img.height - 4), img)  # 아래 맞춤
    return canvas


def square(path: str) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    box = im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    im = im.crop(box)
    side = max(im.size)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - im.width) // 2, side - im.height), im)
    return sq


for c in chars:
    sq = square(os.path.join(SRC, c["image"]))
    im = sq
    fit(sq, 512).save(os.path.join(OUT, c["id"] + ".png"), optimize=True)
    fit(sq, 256).save(os.path.join(OUT, c["id"] + "_s.png"), optimize=True)
    print(c["id"], im.size)

if os.path.isdir(RESULTS):
    os.makedirs(RESULTS_OUT, exist_ok=True)
    manifest = json.load(open(os.path.join(RESULTS, "manifest.json"), encoding="utf-8"))["characters"]
    for c in manifest:
        for state, info in c["images"].items():
            fit(square(os.path.join(RESULTS, info["file"])), 512).save(os.path.join(RESULTS_OUT, "%s_%s.png" % (c["id"], state)), optimize=True)
        print("result", c["id"])
