# go-stop
고스톱

## 웹으로 플레이 (GitHub Pages)

`main` 에 push 하면 `.github/workflows/pages.yml` 이 웹 빌드를 만들고 브라우저 스모크를 통과한 뒤 GitHub Pages 로 배포한다.

- 주소: https://gyuha.github.io/go-stop/
- 처음 한 번만 저장소 **Settings → Pages → Source: GitHub Actions** 로 켠다.
- 로컬 빌드: `task web-build` → `build/web/` (Godot 4.7.2 + 웹 내보내기 템플릿 필요)
- 로컬에서 열어 보기: `python3 -m http.server -d build/web 8000` 후 http://localhost:8000/
- 브라우저 스모크: `task web-smoke` (`pip install playwright pillow && playwright install chromium` 필요)
- 웹 빌드는 스레드 없는 템플릿이라 Pages 처럼 COOP/COEP 헤더를 못 붙이는 곳에서도 돈다. `build/web` 용량이 150MB 를 넘지 않게 `export_presets.cfg` 의 `exclude_filter` 로 쓰지 않는 에셋을 뺀다.
