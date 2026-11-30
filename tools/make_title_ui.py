#!/usr/bin/env python3
"""타이틀 화면용 그림을 화면 크기에 맞게 줄인다.
assets/title_screen/menu_v2/layout.json 의 이미지 층마다, 배치된 크기(1080x1920 기준 px)에 맞춰
assets/title_screen/ui/<층 id>.png 로 저장한다. 원본은 그대로 둔다(1254px 캐릭터 5장·2172px 버튼은 모바일 메모리에 부담).
사용: python3 tools/make_title_ui.py   (Pillow 필요)"""
import json
import os
import sys
from PIL import Image

# 인자 없이 쓰면 타이틀 팩. `python3 tools/make_title_ui.py assets/records_screen assets/records_screen/ui` 처럼 다른 팩도 같은 방식으로 줄인다.
BASE = os.path.join(os.path.dirname(__file__), "..", "assets", "title_screen")
PACK = os.path.join(os.path.dirname(__file__), "..", sys.argv[1]) if len(sys.argv) > 1 else os.path.join(BASE, "menu_v2")
OUT = os.path.join(os.path.dirname(__file__), "..", sys.argv[2]) if len(sys.argv) > 2 else os.path.join(BASE, "ui")
os.makedirs(OUT, exist_ok=True)
layout = json.load(open(os.path.join(PACK, "layout.json"), encoding="utf-8"))
for layer in layout["layers"]:
    if layer.get("type") != "image":
        continue
    if layer["id"] == "settings_button":  # 설정은 게임 안 메뉴로 옮겨 타이틀에 설정 버튼이 없다(meta/title.gd HIDDEN_LAYERS)
        continue
    im = Image.open(os.path.join(PACK, layer["image"]))
    if layer["id"] == "background":
        im = im.convert("RGB")  # 배경은 사각형 전체를 덮는 그림이라 알파가 필요 없다
        target = im.size  # 원본(941x1672)이 이미 화면 해상도에 가깝다
    else:
        im = im.convert("RGBA")
        box = (int(layer["width"]), int(layer["height"]))
        im.thumbnail(box, Image.LANCZOS)  # contain: 비율 유지로 상자 안에 맞춤
        target = im.size
    path = os.path.join(OUT, layer["id"] + ".png")
    im.save(path, optimize=True)
    print(layer["id"], target, os.path.getsize(path) // 1024, "KB")
