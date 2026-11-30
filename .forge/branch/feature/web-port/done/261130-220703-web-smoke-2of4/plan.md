<!-- forge-slug: web-smoke-2of4 -->
<!-- task: 27 -->
<!-- priority: high -->
<!-- part: 2/4 -->
<!-- tdd: off -->
# 웹 검증: 실제 브라우저에서 부팅하고 매치까지 들어가는 스모크

## Goal / Non-goals
- Goal: `tools/web_smoke.py` 가 `build/web` 을 COOP/COEP 헤더 없이 서빙하고 Playwright Chromium 으로 부팅(boot)과 타이틀→매치 진입(match)을 검증한다. 웹에서만 터지는 문제를 고친다.
- Non-goals: CI 연결(3of4), 게시(4of4). 게임 규칙·점수·AI 변경. 기존 테스트 기대값 변경.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- Definition of Done:
  - `/Users/gyuha/.local/share/mise/installs/python/3.14.2/bin/python tools/web_smoke.py --stage boot` 종료 코드 0 (착수 전: 파일 없음으로 실패 — forward check)
  - `/Users/gyuha/.local/share/mise/installs/python/3.14.2/bin/python tools/web_smoke.py --stage match` 종료 코드 0 (forward check)
  - **가짜 통과 방지**: 스크립트에 `--break-check` 같은 내부 옵션 없이도, `build/web/index.pck` 를 임시로 빈 파일로 바꾸면 `--stage boot` 가 비-0 으로 끝나는 것을 한 번 재현한다(적색 확인) — 이 재현은 run.md 에 기록한다.
  - `grep -c 'screen: ' meta/app.gd` ≥ 1 (화면 전환 로그가 실제로 찍히는 곳이 있다 — 착수 전 0, forward check)
  - `bash tests/gd.sh -s res://tests/run_all.gd` → `failed=0` (회귀 방지 — 착수 전 606/0)

## Work slices
- [ ] S1. 화면 전환 시 `print("screen: <이름>")` 한 줄을 남긴다(title·lobby·match 등 라우터 한 곳) — completion criterion: DoD 4번째 항목, 데스크톱 실행·테스트에 영향 없음(전체 테스트 failed=0)
- [ ] S2. `tools/web_smoke.py` 를 만든다(서빙 · pageerror/console error/`SCRIPT ERROR` 수집 · 캔버스 색 8종 이상 · `--stage boot|match` · `--url` 로 라이브 URL 지원) — completion criterion: DoD 1·2번째 항목 (depends: S1)
- [ ] S3. 스크립트가 거짓 통과하지 않음을 빈 pck 로 한 번 재현한다 — completion criterion: 비-0 종료 확인을 run.md 에 기록 (depends: S2)
- [ ] S4. `Taskfile.yml` 에 `web-smoke` 를 추가하고, 스모크가 드러낸 웹 전용 문제를 고친다 — completion criterion: `task web-smoke` 종료 코드 0, 전체 테스트 failed=0 (depends: S3)
