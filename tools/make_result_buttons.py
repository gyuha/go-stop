#!/usr/bin/env python3
"""결과 화면 하단의 두 버튼 그림(504×290)을 타이틀 시작 버튼 그림에서 만든다 (Pillow 필요).

assets/title_screen/ui/start_button.png(870×290) 는 알약 모양에 양 끝 꽃 장식과 위쪽 문양이 있다.
높이(290)를 그대로 두고 폭만 504 로 줄이려고, 장식(양 끝·위쪽 문양)은 건드리지 않고 그 사이의 '빈 붉은 구간'에서
가운데 열만 잘라 낸다. 그림을 늘이거나 줄이지 않으니 장식이 일그러지지 않는다.

  assets/result_screen/ui/primary_button.png  붉은색 (확인 · 다시하기)
  assets/result_screen/ui/lobby_button.png    초록(청록) (그만하기) — 게임 메뉴의 '나가기' 버튼과 같은 변환(UiTheme._dialog_texture)

사용: python3 tools/make_result_buttons.py   (또는 task result-buttons) — 만든 뒤 godot --headless --path . --import
"""
import colorsys
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "assets", "title_screen", "ui", "start_button.png")
OUT = os.path.join(ROOT, "assets", "result_screen", "ui")
TARGET_W = 504
# 원본 870×290 의 구간(열 번호, 양 끝 포함). 장식은 건드리지 않는다.
LEFT_CAP = (0, 119)       # 왼쪽 꽃·마름모·소용돌이
STRIP_A = (120, 391)      # 왼쪽 장식과 위쪽 문양 사이의 빈 붉은 구간
CREST = (392, 478)        # 위쪽 문양
STRIP_B = (479, 749)      # 위쪽 문양과 오른쪽 장식 사이의 빈 붉은 구간
RIGHT_CAP = (750, 869)    # 오른쪽 꽃·마름모·소용돌이


def cut_middle(strip, drop):
    """구간 (a, b) 에서 가운데 drop 열을 잘라 남는 열 번호 목록을 돌려준다(양 끝은 남겨 이음매를 숨긴다)."""
    a, b = strip
    n = b - a + 1
    keep = n - drop
    left = keep // 2
    right = keep - left
    return list(range(a, a + left)) + list(range(b - right + 1, b + 1))


def build_red(src):
    w, _ = src.size
    drop_total = w - TARGET_W
    drop_a = drop_total // 2
    drop_b = drop_total - drop_a
    cols = (list(range(LEFT_CAP[0], LEFT_CAP[1] + 1)) + cut_middle(STRIP_A, drop_a)
            + list(range(CREST[0], CREST[1] + 1)) + cut_middle(STRIP_B, drop_b)
            + list(range(RIGHT_CAP[0], RIGHT_CAP[1] + 1)))
    assert len(cols) == TARGET_W, len(cols)
    out = Image.new("RGBA", (TARGET_W, src.size[1]))
    for i, x in enumerate(cols):
        out.paste(src.crop((x, 0, x + 1, src.size[1])), (i, 0))
    return out


def to_green(img):
    """붉은 표면만 청록으로 바꾼다 — 금장·명암·투명도는 그대로(game/ui_theme.gd 의 'red' 종류와 같은 식)."""
    out = img.copy()
    px = out.load()
    for y in range(out.size[1]):
        for x in range(out.size[0]):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            if s > 0.35 and (h < 0.035 or h > 0.94):
                nh, ns, nv = 0.49, s * 0.90, 0.16 + v * 0.43
                nr, ng, nb = colorsys.hsv_to_rgb(nh, ns, nv)
                px[x, y] = (round(nr * 255), round(ng * 255), round(nb * 255), a)
    return out


def main():
    src = Image.open(SRC).convert("RGBA")
    red = build_red(src)
    red.save(os.path.join(OUT, "primary_button.png"), optimize=True)
    to_green(red).save(os.path.join(OUT, "lobby_button.png"), optimize=True)
    print("OK", red.size)


if __name__ == "__main__":
    main()
