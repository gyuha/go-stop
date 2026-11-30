<!-- forge-slug: ui-popups-restyle -->
<!-- task: 13 -->
<!-- part: 4/5 -->
<!-- tdd: off -->
# 팝업 재스타일: 바닥 선택·국진·결과·고스톱·흔들기·파산·메뉴

## Goal / Non-goals
- Goal: 모든 팝업을 참고 구성의 스타일로 통일한다. 어두운 청록 패널 + 연두 테두리, 흰 큰 제목, 초록·빨강 광택 버튼(plan 2). (1) 바닥 선택: 제목 "어떤 것을 먹을까요?" + **버튼 없이 큰 카드 두 장 탭**. (2) 국진: "국진을 피로 쓸까요?" + 카드 이미지 + 아니요(빨강)/예(초록), 예=쌍피. (3) 결과: "이겼습니다!"/"졌습니다"/"나가리", 노란 수식 "점N냥 × M점 × K배", 큰 금색 "+N냥"(졌으면 빨강 "-N냥"), 초록 "확인", 내역 아이콘 버튼(박·고·흔들기 내역 펼침). (4) 고/스톱·흔들기·파산·메뉴 팝업도 같은 패널·버튼.
- Non-goals: 새 팝업 종류, 규칙 변경, 결과 화면 흐름 변경(확인 = 가능하면 다음 판, 아니면 로비).

## Source of truth
- Glossary terms: none
- Related ADRs: none
- 참고: loop.md "참고 기준" 팝업 항목, `UiTheme`(plan 1), 버튼 이미지(plan 2), 기존 `game/popups/*`, `meta/bankrupt_popup.gd`, `meta/result.gd`
- Definition of Done:
  1. `bash tests/gd.sh -s res://tests/run_all.gd | tail -1` → `failed=0` (기존 `test_PRES_screen_*_popup_flow`, `test_META_*` 포함. 버튼 순서·값 계약 유지: 국진 [아니요(false), 예(true)], 결과 [확인("again"), 로비로("lobby")], 바닥 선택은 카드 버튼 2개)
  2. `grep -c '^PASS .*test_UI_popup_'` → `8` 이상, 이름에 `panel_style` `select_floor_cards` `kookjin_yes_no` `result_formula` `result_amount` `menu_popup` `go_stop_style` `bankrupt_style` 포함
  3. 결과 문구가 규칙 결과와 일치: `result_formula`는 `점{점당}냥 × {점수}점 × {배수}배` 에서 배수가 `고·흔들기·박·나가리`의 곱과 같고(예: 8점, 점당 30, 광박 → 2배), `result_amount`는 `+{delta}냥`/`-{|delta|}냥` 이 `WalletService.settle`의 delta와 같다(올인이면 실제 낸 금액)
  4. 팝업 패널 스타일은 노드 속성으로 검증: 배경색이 어두운 청록(명도 낮음), 테두리색이 연두 계열이고 두께 ≥ 3, 버튼 색은 초록/빨강 계열 (`test_UI_popup_panel_style`)
  5. `core/`·`ai/` 수정 없음: `git diff --stat main -- core ai | wc -l` → `0`

## Work slices
- [ ] S1. `PopupBase` 재작성(패널·제목·본문·버튼 스타일을 `UiTheme`로, 버튼 종류 `green`/`red`/`neutral`), 기존 `buttons`·`values`·`chosen` 계약 유지 — completion criterion: DoD 1, 4
- [ ] S2. 바닥 선택(버튼 없이 큰 카드 탭)·국진(카드 + 아니요/예) — completion criterion: `test_UI_popup_select_floor_cards`, `test_UI_popup_kookjin_yes_no`
- [ ] S3. 결과 팝업: 수식·금액·확인·내역 아이콘. `meta/result.gd`가 `point_value`(방 점당)와 `delta`를 넘긴다. 점수·배수는 `result` 사전에서 계산(`Settlement` 결과의 multipliers 곱) — completion criterion: DoD 3
- [ ] S4. 고/스톱·흔들기·파산·메뉴 팝업 통일 — completion criterion: `test_UI_popup_go_stop_style`, `…_bankrupt_style`, `…_menu_popup`
- [ ] S5. `tests/test_ui_popups.gd` — completion criterion: DoD 2 (depends: S1~S4)
