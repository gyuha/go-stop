# RUN — 웹 빌드: Web 프리셋과 export 가 한 번에 성공하게 한다

## 슬라이스별 결과
- S1 Web 프리셋(nothreads, GL Compatibility, 제외 필터) 작성 — ✅ as planned
- S2 `task web-build` 추가 — ✅ as planned (실행 종료 0, 산출물 3종 생성)
- S3 export 로그 점검 — ✅ as planned (SCRIPT ERROR 0건, 오류 줄 0건; Firebase 애드온은 Android/iOS 전용 export 플러그인이라 웹에서 걸리지 않음)
- S4 용량 조정 — ✅ as planned (225,444KB → 186,644KB → 148,372KB)

## DoD baseline → after
- `grep -c 'platform="Web"' export_presets.cfg`: 파일 없음 → 1
- `grep -c 'variant/thread_support=false' export_presets.cfg`: 파일 없음 → 1
- `godot --headless --path . --export-release "Web" build/web/index.html`: 프리셋 없음(실패) → 종료 코드 0
- index.html·index.wasm·index.pck 존재: 없음 → 5,454 / 39,514,754 / 110,415,152 바이트
- `du -sk build/web` ≤ 153600: 없음 → 148384
- export 로그 `SCRIPT ERROR` 0건: → 0 (같은 명령이 export 종료 코드 0 과 함께 실제로 돌았음을 확인)
- `bash tests/gd.sh -s res://tests/run_all.gd`: 606/0 → 606/0 (회귀 방지 항목이라 착수 전에도 통과 — 변화 없음이 기대 결과)

## 기록
- 제외 필터는 `*` 가 `/` 를 넘어 매치되는 점 때문에 `assets/stage_select/*.png` 같은 글롭을 쓰지 않고 파일을 하나씩 적었다(그렇지 않으면 `ui/` 아래 실제로 쓰는 이미지까지 빠진다).
- 뺀 것: docs·tests·tools·build·resource·old·.forge·.agents·.claude·.github, 코드에서 한 번도 경로로 부르지 않는 화면별 최상위 PNG(런타임은 `assets/<화면>/ui/` 만 로드 — meta/lobby.gd:6, meta/stats.gd:6, meta/result.gd:8, meta/title.gd:6), 미리보기·비교 이미지, 안드로이드/iOS 아이콘 원본. 레이어 id 검증에서 ui/ 에 PNG 가 없는 id 들은 라벨·딤 등 이미지가 아닌 레이어로 보이나(Inferred) 결과·기록 화면은 아직 브라우저로 열어 보지 않았다 — 2of4 스모크에서 확인한다.
- 위험: 용량 한도(153600KB)에 5MB 가량밖에 여유가 없다. 에셋이 늘면 바로 넘는다.
- 위험: `export_presets.cfg` 가 저장소에 새로 생겼다(Web 프리셋 하나뿐). Taskfile 의 안드로이드 작업은 같은 파일의 `[preset.1]` 을 읽는데, 기존 로컬 사본이 있다면 합쳐야 한다.

## Rulings
- 실행 경로: workflow 대신 직접 실행 (recommended default, auto-selected) — 변경이 프리셋 1개·Taskfile 1항목으로 작아 서브에이전트가 이득이 없다.
- tdd: off (config 기본값, auto-selected) — .forge/config.json 에 tdd 키가 없다.
