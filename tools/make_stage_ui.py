#!/usr/bin/env python3
"""상대 선택 화면(assets/stage_select) 그림을 화면 크기에 맞게 줄인다. 원본은 그대로 둔다.
layout.json(1080x1920 기준)의 배치 크기에 맞춰 ui/ 에 저장한다.
  background.png   원본 그대로(RGB 941x1672)
  card_frame.png   288x350 상자에 contain
  detail_panel.png 나인패치 원본(2172x724, 여백 220/180)을 폭 940 으로 줄임 → 여백 95/78
  action_button.png 780x260 (시작 버튼 820x260 상자에 contain, 처음으로 버튼은 이것을 줄여 쓴다)
사용: python3 tools/make_stage_ui.py   (Pillow 필요)"""
import os
from PIL import Image

BASE = os.path.join(os.path.dirname(__file__), "..", "assets", "stage_select")
OUT = os.path.join(BASE, "ui")
os.makedirs(OUT, exist_ok=True)


def save(im: Image.Image, name: str) -> None:
    path = os.path.join(OUT, name)
    im.save(path, optimize=True)
    print(name, im.size, os.path.getsize(path) // 1024, "KB")


save(Image.open(os.path.join(BASE, "background.png")).convert("RGB"), "background.png")
frame = Image.open(os.path.join(BASE, "card_frame.png")).convert("RGBA")
frame.thumbnail((288, 350), Image.LANCZOS)
save(frame, "card_frame.png")
panel = Image.open(os.path.join(BASE, "detail_panel.png")).convert("RGBA")
w = 940
panel = panel.resize((w, round(panel.height * w / panel.width)), Image.LANCZOS)
save(panel, "detail_panel.png")
btn = Image.open(os.path.join(BASE, "action_button.png")).convert("RGBA")
btn.thumbnail((820, 260), Image.LANCZOS)
save(btn, "action_button.png")
