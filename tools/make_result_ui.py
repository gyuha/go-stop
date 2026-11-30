#!/usr/bin/env python3
"""결과 화면(assets/result_screen) 그림을 화면 크기에 맞게 줄인다. 원본·zip·캐릭터 15장은 그대로 둔다.
  background.png        원본 그대로(RGB 941x1672)
  settlement_panel.png  나인패치 원본(2172x724, 여백 180/160)을 여백 65 에 맞게 줄임 → 784x261, 여백 65/58
  primary_button.png    844x270 상자에 contain
  lobby_button.png      304x114 상자에 contain
사용: python3 tools/make_result_ui.py   (Pillow 필요)"""
import os
from PIL import Image

BASE = os.path.join(os.path.dirname(__file__), "..", "assets", "result_screen")
OUT = os.path.join(BASE, "ui")
os.makedirs(OUT, exist_ok=True)


def save(im: Image.Image, name: str) -> None:
    path = os.path.join(OUT, name)
    im.save(path, optimize=True)
    print(name, im.size, os.path.getsize(path) // 1024, "KB")


save(Image.open(os.path.join(BASE, "background.png")).convert("RGB"), "background.png")
panel = Image.open(os.path.join(BASE, "settlement_panel.png")).convert("RGBA")
f = 65 / 180
save(panel.resize((round(panel.width * f), round(panel.height * f)), Image.LANCZOS), "settlement_panel.png")
for name, box in [("primary_button.png", (844, 270)), ("lobby_button.png", (304, 114))]:
    im = Image.open(os.path.join(BASE, name)).convert("RGBA")
    im.thumbnail(box, Image.LANCZOS)
    save(im, name)
