<!-- forge-slug: ui-match-screen-reskin -->
<!-- task: 12 -->
<!-- part: 3/5 -->
<!-- tdd: off -->
# 게임 화면 재구성: 상단 바·정보줄·임박 태그·피박 표시·메뉴

## Goal / Non-goals
- Goal: `MatchScreen`을 참고 구성에 맞춘다. (1) 상단 바 "레벨 · 점당 N냥 · N판째 · 메뉴". (2) 상대/내 정보줄: 보유 냥(천 단위 + "만" 표기), 흔들기 종 아이콘+횟수, 뻑 아이콘+횟수, 점수 상자, 내 쪽에 "선" 태그. (3) 획득패 그룹 아래 "임박" 태그(고도리·홍단·청단·초단·광 등 한 장 남은 조합, 미공개 카드가 남아 있을 때만). (4) 내 피가 피박 기준 이하이고 상대가 피 점수를 낼 가능성이 있으면 "피박" 경고 스탬프(글자는 `Label`, 회전·외곽선). (5) 우상단 "메뉴" 버튼 → 메뉴 팝업(계속하기/나가기). 배경은 plan 2의 펠트 이미지.
- Non-goals: 팝업 재디자인(plan 4), "큰 판" 규칙, `core/`·`ai/` 변경.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: loop.md "참고 기준", `UiTheme`·`LayoutSpec`(plan 1), 생성 자산(plan 2), 기존 `game/match_screen.gd`
- Definition of Done:
  1. `bash tests/gd.sh -s res://tests/run_all.gd | tail -1` → `failed=0` (기존 `test_PRES_screen_*`, E2E 포함. `나가기` 버튼은 메뉴 팝업 안으로 옮겨지므로 해당 테스트는 새 경로로 고친다)
  2. `bash tests/gd.sh -s res://tests/e2e_autoplay.gd -- --matches 10` → `E2E matches=10 completed=10 errors=0`, `-- --human-script --matches 3` → `E2E human_matches=3 completed=3 errors=0`
  3. 새 `test_UI_layout_*` 가 추가되어 `grep -c '^PASS .*test_UI_layout_'` → 이전 값보다 6 이상 증가(정보줄·상단 바·태그·메뉴 위치 단언)
  4. 임박 태그 판정이 규칙 기준으로 맞다: 홍단 2장 + 나머지 1장이 미공개 → 태그 있음, 이미 상대 손에 있음이 **보이는** 경우는 없다(관찰 가능한 정보만 사용). `test_UI_layout_imminent_tag_*` 통과
  5. 정보줄 숫자는 상태와 일치: 보유 냥 표기("1만2300냥" 형식 포맷터 `UiTheme.money_text`), 흔들기·뻑 횟수가 `GameState`와 같다 (`test_UI_layout_info_row_matches_state`)
  6. `core/`·`ai/` 수정 없음: `git diff --stat main -- core ai | wc -l` → `0`

## Work slices
- [ ] S1. 상단 바(`TopBar`): 방 이름("레벨N"), 점당 금액("점N냥"), "N판째", 메뉴 버튼. `MatchScreen.setup` 인자로 `room`·`game_no`를 받는다. `App`이 방 입장 후 판 수를 센다(앱 메모리) — completion criterion: DoD 3
- [ ] S2. 정보줄: 보유 냥 포맷터, 점수 상자(`UiTheme` 스타일), 아이콘+횟수, "선" 태그 — completion criterion: DoD 5 (depends: plan 2 자산)
- [ ] S3. 임박 태그와 피박 스탬프 계산(`game/hints.gd`, 관찰 가능한 정보만) 및 표시 — completion criterion: DoD 4
- [ ] S4. 메뉴 팝업(계속하기/나가기) — 기존 나가기 흐름(`leave_requested`)과 연결, 테스트 갱신 — completion criterion: DoD 1
- [ ] S5. 배경 이미지·테마 적용, 기존 라벨 정리 — completion criterion: DoD 1, 2
