#!/usr/bin/env python3
"""웹 빌드 스모크: 실제 브라우저(Playwright Chromium)에서 부팅하고 매치 화면까지 들어가 본다.

  python3 tools/web_smoke.py --stage boot                 # 타이틀까지 뜨는가
  python3 tools/web_smoke.py --stage match                # 타이틀 → 로비 → 매치 → 카드 한 장
  python3 tools/web_smoke.py --stage match --url https://gyuha.github.io/go-stop/

--url 이 없으면 build/web 을 COOP/COEP 헤더 없는 평범한 HTTP 로 서빙한다(GitHub Pages 와 같은 조건).
화면 전환은 게임이 찍는 'screen: <이름>' 로그(meta/app.gd)로 확인한다.
통과하면 종료 코드 0, 하나라도 어긋나면 1. 필요: pip install playwright pillow && playwright install chromium
"""
import argparse
import functools
import http.server
import io
import socketserver
import sys
import threading
import time
from pathlib import Path

from PIL import Image, ImageChops
from playwright.sync_api import sync_playwright

VIEW = {"width": 720, "height": 1280}
TITLE_START = (360, 1025)  # 타이틀의 '시작' 버튼 (720x1280 기준)
LOBBY_START = (360, 1160)  # 로비의 '대결 시작' 버튼 (첫 방이 기본 선택)
HAND_CLIP = {"x": 0, "y": 1060, "width": 720, "height": 220}  # 내 손패 띠
HAND_XS = [60, 150, 230, 320, 400, 480, 560, 650]
MIN_COLORS = 8  # 캔버스가 비어 있지 않다고 볼 최소 색 수


def serve(directory: Path) -> tuple[socketserver.TCPServer, str]:
    class Quiet(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *args):
            pass

    server = socketserver.TCPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=str(directory)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server, f"http://127.0.0.1:{server.server_address[1]}/index.html"


def color_count(png: bytes) -> int:
    img = Image.open(io.BytesIO(png)).convert("RGB").resize((180, 320))
    return len(img.getcolors(maxcolors=1 << 24) or [])


def changed_fraction(a: bytes, b: bytes) -> float:
    """두 스크린샷에서 눈에 띄게 달라진 픽셀 비율."""
    ia, ib = Image.open(io.BytesIO(a)).convert("L"), Image.open(io.BytesIO(b)).convert("L")
    diff = ImageChops.difference(ia, ib).point(lambda v: 255 if v > 40 else 0)
    return diff.histogram()[255] / (diff.width * diff.height)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--stage", choices=["boot", "match"], required=True)
    ap.add_argument("--url", help="이미 떠 있는 주소. 없으면 --dir 을 로컬로 서빙한다")
    ap.add_argument("--dir", default=str(Path(__file__).resolve().parent.parent / "build" / "web"))
    ap.add_argument("--timeout", type=float, default=60, help="화면 하나를 기다리는 최대 초")
    ap.add_argument("--shots", help="스크린샷을 저장할 폴더")
    args = ap.parse_args()

    server = None
    url = args.url
    if not url:
        if not (Path(args.dir) / "index.html").exists():
            print(f"FAIL: {args.dir}/index.html 이 없다 — task web-build 를 먼저 돌린다")
            return 1
        server, url = serve(Path(args.dir))

    logs: list[tuple[str, str]] = []
    problems: list[str] = []
    shots = Path(args.shots) if args.shots else None
    if shots:
        shots.mkdir(parents=True, exist_ok=True)

    def shot(page, name: str, **kw) -> bytes:
        png = page.screenshot(**kw)
        if shots:
            (shots / f"{name}.png").write_bytes(png)
        return png

    def wait_screen(page, name: str) -> bool:
        deadline = time.time() + args.timeout
        while time.time() < deadline:
            if any(t == f"screen: {name}" for _, t in logs):
                return True
            page.wait_for_timeout(250)  # time.sleep 은 Playwright 이벤트(콘솔 로그) 처리를 막는다
        return False

    with sync_playwright() as p:
        browser = p.chromium.launch()
        page = browser.new_context(viewport=VIEW).new_page()
        page.on("console", lambda m: logs.append((m.type, m.text)))
        page.on("pageerror", lambda e: logs.append(("pageerror", str(e))))
        page.on("requestfailed", lambda r: logs.append(("requestfailed", r.url)))
        page.on("response", lambda r: logs.append(("http%d" % r.status, r.url)) if r.status >= 400 else None)
        page.goto(url)

        if not wait_screen(page, "title"):
            problems.append(f"{args.timeout:.0f}초 안에 'screen: title' 이 찍히지 않았다(부팅 실패)")
        else:
            page.wait_for_timeout(1500)
            colors = color_count(shot(page, "boot"))
            if colors < MIN_COLORS:
                problems.append(f"타이틀 캔버스가 비어 있다(색 {colors}종 < {MIN_COLORS})")

        if args.stage == "match" and not problems:
            page.mouse.click(*TITLE_START)
            if not wait_screen(page, "lobby"):
                problems.append("타이틀에서 '시작'을 눌렀는데 'screen: lobby' 가 찍히지 않았다")
            else:
                page.wait_for_timeout(1500)  # 화면 전환 띠가 입력을 막는 동안
                page.mouse.click(*LOBBY_START)
                if not wait_screen(page, "match"):
                    problems.append("로비에서 '대결 시작'을 눌렀는데 'screen: match' 가 찍히지 않았다")
                else:
                    page.wait_for_timeout(5000)  # 패 돌리기 연출
                    before = shot(page, "match-before", clip=HAND_CLIP)
                    moved = 0.0
                    for x in HAND_XS:
                        page.mouse.click(x, 1160)
                        page.wait_for_timeout(500)
                        page.mouse.click(x, 1160)  # 한 번 눌러 고르고 한 번 더 눌러 낸다(탭 방식에 따라)
                        page.wait_for_timeout(1500)
                        moved = changed_fraction(before, shot(page, "match-after", clip=HAND_CLIP))
                        if moved > 0.02:
                            break
                    if moved <= 0.02:
                        problems.append(f"손패를 눌러도 손패 영역이 바뀌지 않았다(변화 {moved:.1%})")
        browser.close()
    if server:
        server.shutdown()

    for kind, text in logs:
        bad = (
            kind in ("error", "pageerror", "requestfailed")
            or kind.startswith("http")
            or "SCRIPT ERROR" in text
            or text.startswith("ERROR:")
        )
        if bad:
            problems.append(f"{kind}: {text[:200]}")

    if problems:
        print(f"FAIL ({args.stage}):")
        for line in problems:
            print("  -", line)
        return 1
    print(f"PASS ({args.stage}): 화면 전환 {[t for _, t in logs if t.startswith('screen: ')]}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
