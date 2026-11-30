<!-- forge-slug: ui-layout-fix-and-theme -->
<!-- task: 10 -->
<!-- part: 1/5 -->
<!-- tdd: off -->
# 시작 화면 배치 버그 수정, UI 테마, 참고 구성에 맞춘 보드 레이아웃

## Goal / Non-goals
- Goal: (1) `BoardView.build_from_state`가 배치를 계산하지 않아 시작 화면에서 카드가 좌상단에 겹치는 버그를 고친다. (2) 색·글자·StyleBox를 한곳에 모은 `UiTheme`를 만든다. (3) 보드 레이아웃을 참고 구성(loop.md "참고 기준")에 맞춘다: 획득패 네 그룹 가로 배치와 장수 배지, 바닥 카드 흩뿌림(기울임), 가운데 더미, 큰 손패(한 줄·겹침).
- Non-goals: 상단 바·정보줄·팝업(후속 계획), 새 이미지 생성(plan 2), 규칙·AI 변경.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: `loop.md`의 "참고 기준" 표, `docs/07-ui-ux-and-assets.md` 2절, 현재 `game/views/board_view.gd`
- Definition of Done:
  1. `bash tests/gd.sh -s res://tests/run_all.gd | grep -c '^PASS .*test_UI_layout_'` → `12` 이상 (사전 상태: 0)
  2. `bash tests/gd.sh -s res://tests/run_all.gd | grep -c '^PASS .*test_UI_initial_layout_not_piled'` → `1`. **적색→녹색 증명**: 이 테스트를 수정 전 `build_from_state`에 적용하면 실패해야 한다(작성 시 한 번 되돌려 실패를 확인하고 `run.md`에 기록)
  3. `bash tests/gd.sh -s res://tests/run_all.gd | tail -1` → `failed=0` (기존 E2E·화면 흐름 테스트 포함 전부)
  4. `grep -rn 'Color(' game/views game/match_screen.gd | wc -l` 이 수정 전보다 늘지 않는다(색은 `UiTheme`로 모은다. 새 색 리터럴 금지, 수정 전 값은 `run.md`에 기록)
  5. `core/`·`ai/` 파일 수정 없음: `git diff --stat main -- core ai | wc -l` → `0`

## Work slices
- [ ] S1. `build_from_state`가 `_compute_targets()`를 호출하도록 고치고, 회귀 테스트 `test_UI_initial_layout_not_piled`(시작 직후 모든 카드 뷰의 `position`이 목표 위치와 같고, 서로 다른 구역 카드가 같은 점에 겹치지 않음) 추가 — completion criterion: DoD 2
- [ ] S2. `game/ui_theme.gd`(`UiTheme`: 배경 청록, 어두운 패널색, 연두 테두리, 초록·빨강 버튼색, 금색·노랑 텍스트, 글자 크기 표, 패널·버튼·점수 상자 `StyleBox` 팩토리) — completion criterion: 새 색 리터럴이 `UiTheme`에만 있음(DoD 4)
- [ ] S3. `game/layout_spec.gd`(참고 기준을 숫자로: 구역별 y 비율 밴드와 허용오차 ±3%, 카드 배율) — `BoardView`가 이 값을 쓴다. 획득패는 네 그룹(광·열·띠·피)이 가로로 나란히, 그룹 안에서 겹침 간격 자동 조절, 그룹 마지막 카드 모서리에 장수 배지(`Label` 배지) — completion criterion: `test_UI_layout_captured_groups_*`
- [ ] S4. 바닥: 월 그룹을 정해진 흩뿌림 위치(참고 구성처럼 가운데를 비우고 주변에 배치)에 놓고 카드마다 결정론적 작은 기울기(±5°, 카드 id로 계산)를 준다. 더미는 가운데에 겹친 뒷면 3장 — completion criterion: `test_UI_layout_floor_*`
- [ ] S5. 손패: 한 줄, 폭 ≥ 화면의 14%, 카드가 많으면 겹쳐서 화면 폭 안에 들어가고 아래 가장자리에 걸친다. 바닥과 맞는 카드 위에 회색 삼각 표시 노드(`mark_hand`가 노란 틴트 대신 삼각을 띄움) — completion criterion: `test_UI_layout_hand_*`
- [ ] S6. `tests/test_ui_layout.gd` — 위 구역 밴드(상단 바 0~5.5%, 상대 획득패 7~17%, 상대 정보줄 20~26%, 바닥 26~52%, 내 정보줄 60~68%, 내 획득패 68~79%, 손패 86~100%)에 각 요소가 들어가는지, 네 그룹 x 순서, 모든 카드가 캔버스 안, 손패 폭·하단 걸침, 삼각 표시 위치, 기울기 범위를 단언. 이름은 `test_UI_layout_…` — completion criterion: DoD 1, 3 (depends: S1, S3, S4, S5)
