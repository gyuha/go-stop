<!-- forge-slug: web-export-1of4 -->
<!-- task: 26 -->
<!-- priority: high -->
<!-- part: 1/4 -->
<!-- tdd: off -->
# 웹 빌드: Web 프리셋과 export 가 한 번에 성공하게 한다

## Goal / Non-goals
- Goal: `export_presets.cfg` 의 Web 프리셋(스레드 없음)으로 `build/web/` 이 만들어지고, 배포에 필요 없는 폴더가 빠져 150MB 이하가 된다.
- Non-goals: 브라우저 실행 검증(2of4), CI 워크플로(3of4), 게시(4of4). Android/iOS 프리셋 생성·수정. 게임 규칙 변경.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- Definition of Done:
  - `grep -c 'platform="Web"' export_presets.cfg` → 1 / `grep -c 'variant/thread_support=false' export_presets.cfg` → 1 (착수 전: `export_presets.cfg` 가 없어 둘 다 실패 — forward check)
  - `godot --headless --path . --export-release "Web" build/web/index.html` 종료 코드 0 (착수 전: 프리셋 없음으로 실패 — forward check)
  - `build/web/` 에 index.html·index.wasm·index.pck 가 각각 1바이트 초과로 존재 (forward check)
  - `du -sk build/web` ≤ 153600 (forward check)
  - export 로그에 `SCRIPT ERROR` 가 0건 (`... 2>&1 | grep -c 'SCRIPT ERROR'` → 0; 명령이 실제로 도는지 export 종료 코드 0 과 함께 확인한다)
  - `bash tests/gd.sh -s res://tests/run_all.gd` → `failed=0` (회귀 방지 — 착수 전에도 통과: 606/0)

## Work slices
- [ ] S1. Web 프리셋을 `export_presets.cfg` 에 만든다(nothreads 템플릿, GL Compatibility, `docs/*,tests/*,tools/*,build/*,resource/*,.forge/*,.agents/*,.claude/*` 제외, 임베드 파일 없음) — completion criterion: 위 DoD 첫 항목 두 개가 1
- [ ] S2. `Taskfile.yml` 에 `web-build`(import 후 export)를 추가한다 — completion criterion: `task web-build` 종료 코드 0 (depends: S1)
- [ ] S3. export 중 나오는 웹 비호환 오류(Firebase 애드온 등)를 고친다 — completion criterion: export 로그 `SCRIPT ERROR` 0건, 산출물 3종 존재 (depends: S2)
- [ ] S4. 용량이 150MB 를 넘으면 제외 필터를 조정한다 — completion criterion: `du -sk build/web` ≤ 153600 (depends: S3)
